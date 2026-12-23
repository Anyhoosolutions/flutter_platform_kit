import '../config/deploy_config.dart';
import '../config/target.dart';
import '../git/deploy_checkout.dart';
import '../git/git_client.dart';
import '../release/tag_trigger.dart';
import '../run/build_environment.dart';
import '../version/app_version.dart';
import '../version/build_number.dart';
import '../version/tool_version.dart';
import '../version/version_defines.dart';

/// Stage a step belongs to.
///
/// - `build` command runs `prepare` + `build`.
/// - `deploy` command runs `prepare` + `deploy` + `record`.
/// - `release` runs all four.
enum PlanPhase { prepare, build, deploy, record }

/// Token in a deploy command replaced by the artifact the build step produced.
const String artifactToken = '{artifact}';

/// Token replaced by the kit's shared SOPS decrypt script. The script is not
/// copied into app repos; it ships next to this tool.
const String decryptScriptToken = '{sops-decrypt}';

/// Where release notes are written for `--release-notes-file`, relative to the
/// repo root.
const String releaseNotesPath = '.anyhoo/build/release-notes.md';

/// Where the build step leaves its manifest, relative to the repo root.
const String manifestPath = '.anyhoo/build/manifest.json';

/// Where the record step writes the deploy record, relative to the repo root.
const String recordPath = '.anyhoo/build/record.json';

/// Scratch files for the GitHub Deployments API calls.
const String githubDeploymentPath = '.anyhoo/build/github-deployment.json';
const String githubDeploymentStatusPath = '.anyhoo/build/github-deployment-status.json';

/// The GitHub environment a deploy is recorded under, e.g. `prod-android`.
String githubEnvironmentName(DeployTarget target, String flavor) => '$flavor-${target.name}';

/// Internal (non-process) step actions the executor knows.
class InternalAction {
  static const resolveVersion = 'resolve-version';
  static const releaseNotes = 'release-notes';
  static const firebaseConfig = 'firebase-config';
  static const remoteConfigDrift = 'rc-drift';
  static const record = 'record-deployment';
  static const githubDeployment = 'github-deployment';
  static const stampFile = 'stamp-file';
}

class PlanStep {
  const PlanStep({
    required this.id,
    required this.title,
    required this.phase,
    this.command,
    this.internal,
    this.data = const {},
    this.workingDirectory = '.',
    this.environment = const {},
    this.produces,
    this.runsOnFailure = false,
  });

  final String id;
  final String title;
  final PlanPhase phase;

  /// Executable followed by arguments (no shell). Null for internal steps.
  final List<String>? command;

  /// One of [InternalAction], for steps the tool performs itself.
  final String? internal;

  /// Parameters for an internal step.
  final Map<String, Object?> data;

  /// Relative to the repo root.
  final String workingDirectory;
  final Map<String, String> environment;

  /// Build output (path or glob, relative to [workingDirectory]) that deploy
  /// steps refer to as [artifactToken].
  final String? produces;

  /// Runs even when an earlier step failed (to record the failure).
  final bool runsOnFailure;

  Map<String, Object?> toJson() => {
    'id': id,
    'title': title,
    'phase': phase.name,
    if (command != null) 'command': command,
    if (internal != null) 'internal': internal,
    if (data.isNotEmpty) 'data': data,
    'workingDirectory': workingDirectory,
    if (environment.isNotEmpty) 'environment': environment,
    if (produces != null) 'produces': produces,
    if (runsOnFailure) 'runsOnFailure': true,
  };
}

/// Everything the planner needs to know about one deploy.
class DeployRequest {
  const DeployRequest({
    required this.target,
    required this.flavor,
    required this.version,
    required this.git,
    required this.now,
    this.buildNumber,
    this.environment = const BuildEnvironment(),
    this.firebaseForce = false,
  });

  final DeployTarget target;
  final FlavorConfig flavor;

  /// Version from pubspec or the trigger tag; its build part is ignored in
  /// favour of [buildNumber].
  final AppVersion version;

  /// Null while unresolved.
  final BuildNumber? buildNumber;
  final GitInfo git;
  final DateTime now;
  final BuildEnvironment environment;

  /// Pass `--force` to `firebase deploy` of the backend (needed to let it
  /// delete functions that no longer exist in the code).
  final bool firebaseForce;

  /// What identifies this deploy: `1.2.3+45` for mobile, `1.2.3+<date>.<sha>`
  /// for everything else.
  String get versionLabel => target.hasBuildNumber
      ? '${version.name}+${buildNumber?.value ?? '<build number>'}'
      : webVersionLabel(version, now, git.shortCommit);

  /// The deploy's record tag, also stamped into the app as APP_RELEASE_ID.
  String get recordTag => recordTagName(target, flavor.name, versionLabel);
}

class DeployPlan {
  const DeployPlan({required this.request, required this.steps, this.checkout});

  final DeployRequest request;
  final List<PlanStep> steps;

  /// Where the deploy will run (a worktree at a commit, or the current
  /// directory). Null when not worked out.
  final DeployCheckoutPlan? checkout;

  Iterable<PlanStep> phase(PlanPhase p) => steps.where((s) => s.phase == p);

  /// Plan restricted to some phases, e.g. only build for `anyhoo_deploy build`.
  DeployPlan only(Set<PlanPhase> phases) =>
      DeployPlan(request: request, checkout: checkout, steps: steps.where((s) => phases.contains(s.phase)).toList());

  /// Same plan, with where it will run.
  DeployPlan withCheckout(DeployCheckoutPlan? checkout) =>
      DeployPlan(request: request, steps: steps, checkout: checkout);

  Map<String, Object?> toJson() => {
    'tool': 'anyhoo_deploy',
    'toolVersion': anyhooDeployVersion,
    'target': request.target.name,
    'flavor': request.flavor.name,
    'firebaseProjectId': request.flavor.firebaseProjectId,
    'version': request.versionLabel,
    'commit': request.git.commit,
    'branch': request.git.branch,
    'dirty': request.git.dirty,
    if (checkout != null) 'deployFrom': checkout!.toJson(),
    'steps': [for (final s in steps) s.toJson()],
  };

  /// Human-readable listing, one block per step. [tokens] replaces
  /// placeholders such as [decryptScriptToken] in the printed commands.
  String render({bool dryRun = true, Map<String, String> tokens = const {}}) {
    final r = request;
    final b = StringBuffer()
      ..writeln(
        'anyhoo_deploy $anyhooDeployVersion'
        '${dryRun ? ' (dry run: nothing is executed)' : ''}',
      )
      ..writeln(
        'Target:   ${r.target.name} / ${r.flavor.name} '
        '(Firebase project ${r.flavor.firebaseProjectId})',
      )
      ..writeln(
        'Version:  ${r.versionLabel}'
        '${_buildSourceNote(r.buildNumber)}',
      )
      ..writeln(
        'Commit:   ${r.git.shortCommit} on ${r.git.branch}'
        '${r.git.dirty ? '  ** uncommitted changes **' : ''}',
      );
    if (checkout != null) b.writeln('Deploys:  ${checkout!.describe()}');
    if (checkout?.note != null) b.writeln('Note:     ${checkout!.note}');
    b.writeln();
    final warning = r.buildNumber?.warning;
    if (warning != null) b.writeln('Warning:  $warning\n');
    for (var i = 0; i < steps.length; i++) {
      final s = steps[i];
      b.writeln('${(i + 1).toString().padLeft(2)}. [${s.phase.name}] ${s.title}');
      if (s.command != null) {
        final dir = s.workingDirectory == '.' ? '' : '(in ${s.workingDirectory}) ';
        final shown = [for (final a in s.command!) tokens[a] ?? a];
        b.writeln('      \$ $dir${shown.map(shellQuote).join(' ')}');
      }
    }
    return b.toString();
  }

  static String _buildSourceNote(BuildNumber? n) => switch (n?.source) {
    null => '',
    BuildNumberSource.explicit => '  (explicit build number)',
    BuildNumberSource.appDistribution => '  (latest App Distribution + 1)',
    BuildNumberSource.fallback => '  (fallback; see warning)',
  };
}

/// Quotes [arg] for display in a POSIX shell. Plans are executed without a
/// shell; this only affects how they are printed.
String shellQuote(String arg) {
  if (arg.isEmpty) return "''";
  if (RegExp(r'^[A-Za-z0-9_@%+=:,./{}-]+$').hasMatch(arg)) return arg;
  return "'${arg.replaceAll("'", r"'\''")}'";
}

/// Secret-file tags a target needs. Entries in `secrets-config.txt` without a
/// tag are always decrypted; tagged ones only when a tag matches.
String secretTagsFor(DeployTarget t) => switch (t) {
  DeployTarget.android => 'android',
  DeployTarget.ios || DeployTarget.testflight => 'ios',
  DeployTarget.macos || DeployTarget.macosTestflight => 'macos',
  DeployTarget.web || DeployTarget.widgetbook => 'web',
  DeployTarget.backend || DeployTarget.remoteconfig => 'backend',
};

String _safe(String s) => s.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');

/// Firebase CLI validates every hosting `public` dir even with
/// `--only hosting:x`, and `--config` must sit next to firebase.json (it
/// becomes the project root). So hosting deploys use a generated one-target
/// config at the repo root.
String isolatedHostingConfigPath(String target) => 'firebase.hosting-deploy-${_safe(target)}.json';

String isolatedRemoteConfigPath(String flavor) => 'firebase.remoteconfig-deploy-${_safe(flavor)}.json';

/// Turns a config + request into the ordered steps to run. This single list is
/// what the CLI executes, what `plan` prints, and what the GUI previews, so
/// they cannot drift apart.
DeployPlan buildPlan(DeployConfig config, DeployRequest r) {
  final flavor = r.flavor;
  if (!flavor.supports(r.target)) {
    throw ArgumentError("Flavor '${flavor.name}' has no ${r.target.name} section in the deploy config.");
  }
  if (r.target == DeployTarget.backend && config.backend == null) {
    throw ArgumentError('The deploy config has no backend: section.');
  }
  if (r.target == DeployTarget.widgetbook && config.widgetbook == null) {
    throw ArgumentError('The deploy config has no widgetbook: section.');
  }

  final steps = <PlanStep>[];
  final app = config.appDirectory;

  // ---- prepare
  if (config.secrets.decrypt) {
    final tags = secretTagsFor(r.target);
    steps.add(
      PlanStep(
        id: 'decrypt-secrets',
        title: 'Decrypt secrets (tags: $tags)',
        phase: PlanPhase.prepare,
        command: [decryptScriptToken, '--tags', tags, '--config', config.secrets.configFile, '.'],
      ),
    );
  }
  final buildsFlutter =
      r.target == DeployTarget.android ||
      r.target == DeployTarget.ios ||
      r.target == DeployTarget.testflight ||
      r.target == DeployTarget.macosTestflight ||
      r.target == DeployTarget.macos ||
      r.target == DeployTarget.web ||
      r.target == DeployTarget.widgetbook;
  if (config.pubGet && r.target != DeployTarget.remoteconfig) {
    steps.add(
      const PlanStep(
        id: 'pub-get',
        title: 'Resolve dependencies (flutter pub get)',
        phase: PlanPhase.prepare,
        command: ['flutter', 'pub', 'get'],
      ),
    );
  }
  if (buildsFlutter) {
    for (var i = 0; i < config.beforeBuild.length; i++) {
      steps.add(
        PlanStep(
          id: 'before-build-${i + 1}',
          title: 'Before build: ${config.beforeBuild[i]}',
          phase: PlanPhase.prepare,
          command: ['sh', '-c', config.beforeBuild[i]],
        ),
      );
    }
  }
  steps.add(
    PlanStep(
      id: 'resolve-version',
      title: 'Resolve version: ${r.versionLabel}',
      phase: PlanPhase.prepare,
      internal: InternalAction.resolveVersion,
    ),
  );

  final stampValues = versionDefineMap(
    versionName: r.version.name,
    buildNumber: r.buildNumber?.value,
    git: r.git,
    buildDate: r.now,
    flavor: flavor.name,
    firebaseProject: flavor.firebaseProjectId,
    environment: r.environment,
    releaseId: r.recordTag,
  );
  final stamp = [for (final e in stampValues.entries) '--dart-define=${e.key}=${e.value}'];
  final buildNumberArg = r.buildNumber?.value.toString() ?? '<build number>';

  List<String> flutterCommon(String target, {List<String> extra = const []}) => [
    '-t',
    target,
    if (flavor.dartDefineFile != null) '--dart-define-from-file=${flavor.dartDefineFile}',
    ...stamp,
    ...extra,
  ];

  final env = <String, String>{
    if (config.secrets.serviceAccountPath != null) 'GOOGLE_APPLICATION_CREDENTIALS': config.secrets.serviceAccountPath!,
  };

  // Release notes are needed by deploy (App Distribution) and the record.
  final notesStep = PlanStep(
    id: 'release-notes',
    title:
        'Write release notes since the last '
        '${r.target.name}/${flavor.name} deploy → $releaseNotesPath',
    phase: PlanPhase.deploy,
    internal: InternalAction.releaseNotes,
  );

  PlanStep hostingConfig(String target) => PlanStep(
    id: 'firebase-config',
    title: 'Isolate hosting target $target → ${isolatedHostingConfigPath(target)}',
    phase: PlanPhase.deploy,
    internal: InternalAction.firebaseConfig,
    data: {'kind': 'hosting', 'target': target, 'path': isolatedHostingConfigPath(target)},
  );

  PlanStep hostingDeploy(String id, String target) => PlanStep(
    id: id,
    title: 'Deploy to Firebase Hosting ($target)',
    phase: PlanPhase.deploy,
    environment: env,
    command: [
      'firebase',
      'deploy',
      '--only',
      'hosting:$target',
      '--config',
      isolatedHostingConfigPath(target),
      '--project',
      flavor.firebaseProjectId,
      '--non-interactive',
    ],
  );

  switch (r.target) {
    case DeployTarget.android:
      final a = flavor.android!;
      steps.add(
        PlanStep(
          id: 'build-android',
          title: 'Build Android APK',
          phase: PlanPhase.build,
          workingDirectory: app,
          produces: a.flavor == null
              ? 'build/app/outputs/flutter-apk/app-release.apk'
              : 'build/app/outputs/flutter-apk/app-${a.flavor}-release.apk',
          command: [
            'flutter',
            'build',
            'apk',
            '--release',
            if (a.flavor != null) ...['--flavor', a.flavor!],
            '--build-name',
            r.version.name,
            '--build-number',
            buildNumberArg,
            ...flutterCommon(flavor.targetFile),
            ...a.buildArgs,
          ],
        ),
      );
      steps.add(notesStep);
      steps.add(_distribute(a.firebaseAppId, a.distributionGroups, env, flavor));
    case DeployTarget.ios:
      final i = flavor.ios!;
      steps.add(
        PlanStep(
          id: 'build-ios',
          title: 'Build iOS IPA (${i.exportMethod})',
          phase: PlanPhase.build,
          workingDirectory: app,
          produces: 'build/ios/ipa/*.ipa',
          command: [
            'flutter',
            'build',
            'ipa',
            '--release',
            if (i.flavor != null) ...['--flavor', i.flavor!],
            '--export-method',
            i.exportMethod,
            '--build-name',
            r.version.name,
            '--build-number',
            buildNumberArg,
            ...flutterCommon(flavor.targetFile),
            ...i.buildArgs,
          ],
        ),
      );
      steps.add(notesStep);
      steps.add(_distribute(i.firebaseAppId, i.distributionGroups, env, flavor));
    case DeployTarget.testflight:
      final t = flavor.testflight!;
      steps.add(
        PlanStep(
          id: 'build-testflight',
          title: 'Build iOS IPA for the App Store',
          phase: PlanPhase.build,
          workingDirectory: app,
          environment: t.buildEnv,
          produces: 'build/ios/ipa/*.ipa',
          command: [
            'flutter',
            'build',
            'ipa',
            '--release',
            if (t.flavor != null) ...['--flavor', t.flavor!],
            '--export-options-plist',
            t.exportOptionsPlist,
            '--build-name',
            r.version.name,
            '--build-number',
            buildNumberArg,
            ...flutterCommon(flavor.targetFile),
            ...t.buildArgs,
          ],
        ),
      );
      steps.add(notesStep);
      steps.add(
        PlanStep(
          id: 'upload-testflight',
          title: 'Upload to App Store Connect (TestFlight)',
          phase: PlanPhase.deploy,
          command: ['sh', '-c', _uploadTestflightScript, 'upload-testflight', artifactToken],
        ),
      );
    case DeployTarget.macosTestflight:
      final t = flavor.macosTestflight!;
      final plainDir = t.flavor == null ? 'Release' : 'Release-${t.flavor}';
      final archive = '$_macosAppStoreDir/${t.archiveScheme}.xcarchive';
      steps.add(
        PlanStep(
          id: 'build-macos',
          title: 'Build macOS app (Flutter config, assets and pods)',
          phase: PlanPhase.build,
          workingDirectory: app,
          command: [
            'flutter',
            'build',
            'macos',
            '--release',
            if (t.flavor != null) ...['--flavor', t.flavor!],
            '--build-name',
            r.version.name,
            '--build-number',
            buildNumberArg,
            ...flutterCommon(flavor.targetFile),
            ...t.buildArgs,
          ],
        ),
      );
      steps.add(
        PlanStep(
          id: 'archive-macos',
          title: 'Archive the macOS app (${t.archiveScheme}, ${t.configuration})',
          phase: PlanPhase.build,
          workingDirectory: app,
          command: [
            'sh',
            '-c',
            'rm -rf "\$1" && shift && exec "\$@"',
            'archive-macos',
            _macosAppStoreDir,
            'xcodebuild',
            'archive',
            '-workspace',
            'macos/Runner.xcworkspace',
            '-scheme',
            t.archiveScheme,
            '-configuration',
            t.configuration,
            '-archivePath',
            archive,
            '-destination',
            'generic/platform=macOS',
            'FLUTTER_BUILD_NAME=${r.version.name}',
            'FLUTTER_BUILD_NUMBER=$buildNumberArg',
          ],
        ),
      );
      steps.add(
        PlanStep(
          id: 'verify-macos-symbols',
          title: 'Check the archive kept the exported symbols',
          phase: PlanPhase.build,
          workingDirectory: app,
          command: [
            'sh',
            '-c',
            _verifyMacosSymbolsScript,
            'verify-macos-symbols',
            'build/macos/Build/Products/$plainDir/*.app',
            '$archive/Products/Applications/*.app',
          ],
        ),
      );
      steps.add(
        PlanStep(
          id: 'export-macos',
          title: 'Export a signed .pkg for the Mac App Store',
          phase: PlanPhase.build,
          workingDirectory: app,
          produces: '$_macosAppStoreDir/export/*.pkg',
          command: [
            'xcodebuild',
            '-exportArchive',
            '-archivePath',
            archive,
            '-exportPath',
            '$_macosAppStoreDir/export',
            '-exportOptionsPlist',
            t.exportOptionsPlist,
            '-allowProvisioningUpdates',
          ],
        ),
      );
      steps.add(notesStep);
      steps.add(
        PlanStep(
          id: 'upload-macos-testflight',
          title: 'Upload to App Store Connect (TestFlight, macOS)',
          phase: PlanPhase.deploy,
          command: ['sh', '-c', _uploadMacosTestflightScript, 'upload-macos-testflight', artifactToken],
        ),
      );
    case DeployTarget.macos:
      final m = flavor.macos!;
      steps.add(
        PlanStep(
          id: 'build-macos',
          title: 'Build macOS app',
          phase: PlanPhase.build,
          workingDirectory: app,
          produces: m.flavor == null
              ? 'build/macos/Build/Products/Release/*.app'
              : 'build/macos/Build/Products/Release-${m.flavor}/*.app',
          command: [
            'flutter',
            'build',
            'macos',
            '--release',
            if (m.flavor != null) ...['--flavor', m.flavor!],
            '--build-name',
            r.version.name,
            ...flutterCommon(flavor.targetFile),
            ...m.buildArgs,
          ],
        ),
      );
      steps.add(notesStep);
      steps.add(
        PlanStep(
          id: 'install-macos',
          title: 'Install into ${m.installDir} (replaces the existing copy)',
          phase: PlanPhase.deploy,
          command: ['sh', '-c', _installMacosScript, 'install-macos', artifactToken, m.installDir],
        ),
      );
    case DeployTarget.web:
      final w = flavor.web!;
      steps.add(
        PlanStep(
          id: 'build-web',
          title: 'Build web',
          phase: PlanPhase.build,
          workingDirectory: app,
          produces: 'build/web',
          command: ['flutter', 'build', 'web', '--release', ...flutterCommon(flavor.targetFile), ...w.buildArgs],
        ),
      );
      steps.add(notesStep);
      steps.add(hostingConfig(w.hostingTarget));
      steps.add(hostingDeploy('deploy-hosting', w.hostingTarget));
    case DeployTarget.widgetbook:
      final wb = config.widgetbook!;
      steps.add(
        PlanStep(
          id: 'build-widgetbook',
          title: 'Build Widgetbook',
          phase: PlanPhase.build,
          workingDirectory: wb.directory,
          produces: 'build/web',
          command: ['flutter', 'build', 'web', '--release'],
        ),
      );
      steps.add(notesStep);
      steps.add(hostingConfig(wb.hostingTarget));
      steps.add(hostingDeploy('deploy-widgetbook', wb.hostingTarget));
    case DeployTarget.backend:
      final be = config.backend!;
      for (final f in be.functions) {
        if (f.install != null) {
          steps.add(
            PlanStep(
              id: 'functions-install-${_safe(f.path)}',
              title: 'Install ${f.path} dependencies',
              phase: PlanPhase.build,
              workingDirectory: f.path,
              command: ['sh', '-c', f.install!],
            ),
          );
        }
        if (f.build != null) {
          steps.add(
            PlanStep(
              id: 'functions-build-${_safe(f.path)}',
              title: 'Build ${f.path}',
              phase: PlanPhase.build,
              workingDirectory: f.path,
              command: ['sh', '-c', f.build!],
            ),
          );
        }
      }
      steps.add(notesStep);
      for (final e in be.experiments) {
        steps.add(
          PlanStep(
            id: 'experiment-${_safe(e)}',
            title:
                'Enable Firebase CLI experiment $e '
                '(a per-machine CLI setting; a fresh CI runner lacks it)',
            phase: PlanPhase.deploy,
            command: ['firebase', 'experiments:enable', e],
          ),
        );
      }
      if (be.stampFile != null) {
        steps.add(
          PlanStep(
            id: 'stamp-backend',
            title: 'Stamp the version into ${be.stampFile} (restored after)',
            phase: PlanPhase.deploy,
            internal: InternalAction.stampFile,
            data: {'path': be.stampFile, 'values': stampValues},
          ),
        );
      }
      steps.add(
        PlanStep(
          id: 'deploy-backend',
          title: 'Deploy ${be.products.join(', ')} to ${flavor.firebaseProjectId}',
          phase: PlanPhase.deploy,
          environment: env,
          command: [
            'firebase',
            'deploy',
            '--only',
            be.products.join(','),
            '--project',
            flavor.firebaseProjectId,
            '--non-interactive',
            if (r.firebaseForce) '--force',
          ],
        ),
      );
      if (be.stampFile != null) {
        steps.add(
          PlanStep(
            id: 'unstamp-backend',
            title: 'Restore ${be.stampFile}',
            phase: PlanPhase.deploy,
            runsOnFailure: true,
            command: ['git', 'checkout', '--', be.stampFile!],
          ),
        );
      }
    case DeployTarget.remoteconfig:
      final template = flavor.remoteConfig!.template;
      final path = isolatedRemoteConfigPath(flavor.name);
      steps.add(notesStep);
      steps.add(
        PlanStep(
          id: 'rc-drift',
          title:
              'Check the live template has no console changes since the '
              'last deploy',
          phase: PlanPhase.deploy,
          environment: env,
          internal: InternalAction.remoteConfigDrift,
          data: {'template': template, 'project': flavor.firebaseProjectId},
        ),
      );
      steps.add(
        PlanStep(
          id: 'firebase-config',
          title: 'Point Firebase at $template → $path',
          phase: PlanPhase.deploy,
          internal: InternalAction.firebaseConfig,
          data: {'kind': 'remoteconfig', 'template': template, 'path': path},
        ),
      );
      steps.add(
        PlanStep(
          id: 'deploy-remoteconfig',
          title:
              'Publish Remote Config to ${flavor.firebaseProjectId} '
              '(replaces the whole live template)',
          phase: PlanPhase.deploy,
          environment: env,
          command: [
            'firebase',
            'deploy',
            '--only',
            'remoteconfig',
            '--config',
            path,
            '--project',
            flavor.firebaseProjectId,
            '--non-interactive',
          ],
        ),
      );
  }

  // ---- record
  final tag = r.recordTag;
  steps.addAll([
    PlanStep(
      id: 'tag-deployment',
      title: 'Tag the deployed commit ($tag)',
      phase: PlanPhase.record,
      command: [
        'git',
        'tag',
        '-a',
        tag,
        r.git.commit,
        '-m',
        'Deployed ${r.target.name}/${flavor.name} ${r.versionLabel}',
      ],
    ),
    PlanStep(
      id: 'push-tag',
      title: 'Push the deploy tag',
      phase: PlanPhase.record,
      command: ['git', 'push', 'origin', tag],
    ),
    PlanStep(
      id: 'record-deployment',
      title:
          'Record the deployment (status success or failed, tool '
          'v$anyhooDeployVersion) → $recordPath',
      phase: PlanPhase.record,
      internal: InternalAction.record,
      runsOnFailure: true,
    ),
    if (config.githubDeployments)
      PlanStep(
        id: 'github-deployment',
        title:
            'Record the deployment on GitHub as a Deployment '
            '(${githubEnvironmentName(r.target, flavor.name)}; best effort)',
        phase: PlanPhase.record,
        internal: InternalAction.githubDeployment,
        runsOnFailure: true,
      ),
  ]);
  return DeployPlan(request: r, steps: steps);
}

/// `$1` is the built .ipa. altool finds the API key in `~/.private_keys`.
const String _uploadTestflightScript = r'''
: "${ASC_KEY_ID:?Set ASC_KEY_ID (App Store Connect API key id)}"
: "${ASC_ISSUER_ID:?Set ASC_ISSUER_ID (App Store Connect issuer id)}"
xcrun altool --upload-app -f "$1" -t ios --apiKey "$ASC_KEY_ID" --apiIssuer "$ASC_ISSUER_ID"
''';

/// Where the macOS TestFlight archive and export go, relative to the app
/// directory. Wiped at the start of each archive.
const String _macosAppStoreDir = 'build/macos-appstore';

/// `$1` is the built .pkg.
const String _uploadMacosTestflightScript = r'''
: "${ASC_KEY_ID:?Set ASC_KEY_ID (App Store Connect API key id)}"
: "${ASC_ISSUER_ID:?Set ASC_ISSUER_ID (App Store Connect issuer id)}"
xcrun altool --upload-package "$1" --type macos --apiKey "$ASC_KEY_ID" --apiIssuer "$ASC_ISSUER_ID"
''';

/// `$1` globs the plain `flutter build macos` app, `$2` the archived app.
/// Archiving strips global symbols unless the Xcode project says otherwise,
/// and plugins that look their native code up by name with `dlsym` (e.g.
/// desktop_drop's `dd_rpc_open`) then crash on launch, only in TestFlight.
const String _verifyMacosSymbolsScript = r'''
for a in $1; do plain=$a; break; done
for a in $2; do archived=$a; break; done
if [ -z "$plain" ] || [ -z "$archived" ]; then
  echo "Cannot find the built apps ($1, $2)." >&2
  exit 1
fi
for b in "$plain"/Contents/MacOS/*; do plainbin=$b; break; done
for b in "$archived"/Contents/MacOS/*; do archivedbin=$b; break; done
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
nm -gUj "$plainbin" | sort > "$tmp/plain"
nm -gUj "$archivedbin" | sort > "$tmp/archived"
if [ ! -s "$tmp/plain" ] || [ ! -s "$tmp/archived" ]; then
  echo "Could not read exported symbols from $plainbin or $archivedbin." >&2
  exit 1
fi
lost=$(comm -23 "$tmp/plain" "$tmp/archived")
if [ -n "$lost" ]; then
  echo "The archive lost $(echo "$lost" | wc -l | tr -d ' ') exported symbols the plain build has:" >&2
  echo "$lost" | sed -n 1,20p >&2
  echo "Set STRIP_STYLE = non-global on the Runner target's Release configs." >&2
  exit 1
fi
echo "All $(wc -l < "$tmp/plain" | tr -d ' ') exported symbols survived archiving."
''';

/// `$1` is the built .app, `$2` the install directory. Quits the installed copy
/// first (only when it exists, since `osascript` asks "where is X?" otherwise)
/// so the bundle is not replaced under a running process.
const String _installMacosScript = r'''
set -e
name=$(basename "$1")
dest="$2/$name"
if [ -d "$dest" ]; then
  osascript -e "tell application \"${name%.app}\" to quit" >/dev/null 2>&1 || true
  sleep 1
  rm -rf "$dest"
fi
ditto "$1" "$dest"
''';

PlanStep _distribute(String appId, List<String> groups, Map<String, String> env, FlavorConfig flavor) => PlanStep(
  id: 'distribute',
  title: 'Upload to Firebase App Distribution',
  phase: PlanPhase.deploy,
  environment: env,
  command: [
    'firebase',
    'appdistribution:distribute',
    artifactToken,
    '--app',
    appId,
    '--project',
    flavor.firebaseProjectId,
    if (groups.isNotEmpty) ...['--groups', groups.join(',')],
    '--release-notes-file',
    releaseNotesPath,
  ],
);
