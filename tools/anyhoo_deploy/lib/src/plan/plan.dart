import '../config/deploy_config.dart';
import '../config/target.dart';
import '../git/git_client.dart';
import '../release/tag_trigger.dart';
import '../version/app_version.dart';
import '../version/build_number.dart';
import '../version/tool_version.dart';
import '../version/version_defines.dart';

/// Stage a step belongs to. `build` and `deploy` can be run separately;
/// `release` runs all four.
enum PlanPhase { prepare, build, deploy, record }

/// Token in a deploy command replaced by the artifact the build step produced.
const String artifactToken = '{artifact}';

/// Where release notes are written for `--release-notes-file`, relative to the
/// repo root.
const String releaseNotesPath = '.anyhoo/build/release-notes.md';

class PlanStep {
  const PlanStep({
    required this.id,
    required this.title,
    required this.phase,
    this.command,
    this.workingDirectory = '.',
    this.environment = const {},
    this.produces,
    this.runsOnFailure = false,
  });

  final String id;
  final String title;
  final PlanPhase phase;

  /// Executable followed by arguments (no shell). Null for steps the tool
  /// performs itself (resolving versions, writing notes, recording).
  final List<String>? command;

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
  });

  final DeployTarget target;
  final FlavorConfig flavor;

  /// Version from pubspec or the trigger tag; its build part is ignored in
  /// favour of [buildNumber].
  final AppVersion version;

  /// Null while unresolved (plain `plan` without App Distribution access).
  final BuildNumber? buildNumber;
  final GitInfo git;
  final DateTime now;

  /// What identifies this deploy: `1.2.3+45` for mobile, `1.2.3+<date>.<sha>`
  /// for everything else.
  String get versionLabel => target.hasBuildNumber
      ? '${version.name}+${buildNumber?.value ?? '<build number>'}'
      : webVersionLabel(version, now, git.shortCommit);
}

class DeployPlan {
  const DeployPlan({required this.request, required this.steps});

  final DeployRequest request;
  final List<PlanStep> steps;

  Iterable<PlanStep> phase(PlanPhase p) => steps.where((s) => s.phase == p);

  /// Plan restricted to some phases, e.g. only build for `anyhoo_deploy build`.
  DeployPlan only(Set<PlanPhase> phases) => DeployPlan(
      request: request,
      steps: steps.where((s) => phases.contains(s.phase)).toList());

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
        'steps': [for (final s in steps) s.toJson()],
      };

  /// Human-readable listing, one block per step.
  String render({bool dryRun = true}) {
    final r = request;
    final b = StringBuffer()
      ..writeln('anyhoo_deploy $anyhooDeployVersion'
          '${dryRun ? ' (dry run: nothing is executed)' : ''}')
      ..writeln('Target:   ${r.target.name} / ${r.flavor.name} '
          '(Firebase project ${r.flavor.firebaseProjectId})')
      ..writeln('Version:  ${r.versionLabel}'
          '${_buildSourceNote(r.buildNumber)}')
      ..writeln('Commit:   ${r.git.shortCommit} on ${r.git.branch}'
          '${r.git.dirty ? '  ** uncommitted changes **' : ''}')
      ..writeln();
    final warning = r.buildNumber?.warning;
    if (warning != null) b.writeln('Warning:  $warning\n');
    for (var i = 0; i < steps.length; i++) {
      final s = steps[i];
      b.writeln(
          '${(i + 1).toString().padLeft(2)}. [${s.phase.name}] ${s.title}');
      if (s.command != null) {
        final dir =
            s.workingDirectory == '.' ? '' : '(in ${s.workingDirectory}) ';
        b.writeln('      \$ $dir${s.command!.map(shellQuote).join(' ')}');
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
  if (RegExp(r'^[A-Za-z0-9_@%+=:,./{}<>-]+$').hasMatch(arg)) return arg;
  return "'${arg.replaceAll("'", r"'\''")}'";
}

/// Turns a config + request into the ordered steps to run. This single list is
/// what the CLI executes, what `plan` prints, and what the GUI previews, so
/// they cannot drift apart.
DeployPlan buildPlan(DeployConfig config, DeployRequest r) {
  final flavor = r.flavor;
  if (!flavor.supports(r.target)) {
    throw ArgumentError(
        "Flavor '${flavor.name}' has no ${r.target.name} section in the deploy config.");
  }
  if (r.target == DeployTarget.backend && config.backend == null) {
    throw ArgumentError('The deploy config has no backend: section.');
  }
  if (r.target == DeployTarget.widgetbook && config.widgetbook == null) {
    throw ArgumentError('The deploy config has no widgetbook: section.');
  }

  final steps = <PlanStep>[];
  final app = config.appDirectory;
  final decrypt = config.secrets.decryptScript;
  if (decrypt != null) {
    steps.add(PlanStep(
        id: 'decrypt-secrets',
        title: 'Decrypt secrets',
        phase: PlanPhase.prepare,
        command: [decrypt]));
  }
  steps.add(PlanStep(
      id: 'resolve-version',
      title: 'Resolve version: ${r.versionLabel}',
      phase: PlanPhase.prepare));
  steps.add(PlanStep(
      id: 'release-notes',
      title: 'Write release notes since the last '
          '${r.target.name}/${flavor.name} deploy → $releaseNotesPath',
      phase: PlanPhase.prepare));

  final stamp = versionDefineArgs(
    versionName: r.version.name,
    buildNumber: r.buildNumber?.value,
    git: r.git,
    buildDate: r.now,
  );
  final buildNumberArg = r.buildNumber?.value.toString() ?? '<build number>';

  List<String> flutterCommon(String target, {List<String> extra = const []}) =>
      [
        '-t',
        target,
        if (flavor.dartDefineFile != null)
          '--dart-define-from-file=${flavor.dartDefineFile}',
        ...stamp,
        ...extra,
      ];

  final env = <String, String>{
    if (config.secrets.serviceAccountPath != null)
      'GOOGLE_APPLICATION_CREDENTIALS': config.secrets.serviceAccountPath!,
  };

  switch (r.target) {
    case DeployTarget.android:
      final a = flavor.android!;
      steps.add(PlanStep(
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
      ));
      steps
          .add(_distribute(a.firebaseAppId, a.distributionGroups, env, flavor));
    case DeployTarget.ios:
      final i = flavor.ios!;
      steps.add(PlanStep(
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
      ));
      steps
          .add(_distribute(i.firebaseAppId, i.distributionGroups, env, flavor));
    case DeployTarget.web:
      final w = flavor.web!;
      steps.add(PlanStep(
        id: 'build-web',
        title: 'Build web',
        phase: PlanPhase.build,
        workingDirectory: app,
        produces: 'build/web',
        command: [
          'flutter',
          'build',
          'web',
          '--release',
          ...flutterCommon(flavor.targetFile),
          ...w.buildArgs,
        ],
      ));
      steps.add(PlanStep(
        id: 'deploy-hosting',
        title: 'Deploy to Firebase Hosting (${w.hostingTarget})',
        phase: PlanPhase.deploy,
        environment: env,
        command: [
          'firebase',
          'deploy',
          '--only',
          'hosting:${w.hostingTarget}',
          '--project',
          flavor.firebaseProjectId,
          '--non-interactive',
        ],
      ));
    case DeployTarget.widgetbook:
      final wb = config.widgetbook!;
      steps.add(PlanStep(
        id: 'build-widgetbook',
        title: 'Build Widgetbook',
        phase: PlanPhase.build,
        workingDirectory: wb.directory,
        produces: 'build/web',
        command: ['flutter', 'build', 'web', '--release'],
      ));
      steps.add(PlanStep(
        id: 'deploy-widgetbook',
        title: 'Deploy to Firebase Hosting (${wb.hostingTarget})',
        phase: PlanPhase.deploy,
        environment: env,
        command: [
          'firebase',
          'deploy',
          '--only',
          'hosting:${wb.hostingTarget}',
          '--project',
          flavor.firebaseProjectId,
          '--non-interactive',
        ],
      ));
    case DeployTarget.backend:
      final be = config.backend!;
      if (be.functionsInstall != null) {
        steps.add(PlanStep(
          id: 'functions-install',
          title: 'Install functions dependencies',
          phase: PlanPhase.build,
          workingDirectory: be.functionsPath,
          command: ['sh', '-c', be.functionsInstall!],
        ));
      }
      if (be.functionsBuild != null) {
        steps.add(PlanStep(
          id: 'functions-build',
          title: 'Build functions',
          phase: PlanPhase.build,
          workingDirectory: be.functionsPath,
          command: ['sh', '-c', be.functionsBuild!],
        ));
      }
      steps.add(PlanStep(
        id: 'deploy-backend',
        title:
            'Deploy ${be.products.join(', ')} to ${flavor.firebaseProjectId}',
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
        ],
      ));
  }

  final tag = recordTagName(r.target, flavor.name, r.versionLabel);
  steps.addAll([
    PlanStep(
      id: 'tag-deployment',
      title: 'Tag this deploy ($tag)',
      phase: PlanPhase.record,
      command: [
        'git',
        'tag',
        '-a',
        tag,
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
      title: 'Record the deployment (status success or failed, tool '
          'v$anyhooDeployVersion)',
      phase: PlanPhase.record,
      runsOnFailure: true,
    ),
  ]);
  return DeployPlan(request: r, steps: steps);
}

PlanStep _distribute(String appId, List<String> groups, Map<String, String> env,
        FlavorConfig flavor) =>
    PlanStep(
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
