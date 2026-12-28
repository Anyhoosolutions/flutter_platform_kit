import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:args/command_runner.dart';
import 'package:path/path.dart' as p;

import '../config/config_issue.dart';
import '../config/deploy_config.dart';
import '../config/target.dart';
import '../git/deploy_checkout.dart';
import '../git/git_client.dart';
import '../plan/plan.dart';
import '../release/release_notes.dart';
import '../release/tag_trigger.dart';
import '../run/app_distribution.dart';
import '../run/app_store_connect.dart';
import '../run/build_environment.dart';
import '../run/events.dart';
import '../run/executor.dart';
import '../run/manifest.dart';
import '../run/process_runner.dart';
import '../run/request_resolver.dart';
import '../version/app_version.dart';
import '../version/build_number.dart';
import '../version/tool_version.dart';

/// Locates the kit's shared SOPS decrypt script, which ships next to this
/// package (`tools/sops_secrets`). Compiled binaries cannot resolve package
/// URIs, so `ANYHOO_SOPS_DECRYPT` overrides.
String? findDecryptScript() {
  final fromEnv = Platform.environment['ANYHOO_SOPS_DECRYPT'];
  if (fromEnv != null && File(fromEnv).existsSync()) return fromEnv;
  final uri = Isolate.resolvePackageUriSync(Uri.parse('package:anyhoo_deploy/anyhoo_deploy.dart'));
  if (uri == null) return null;
  final packageRoot = p.dirname(p.dirname(uri.toFilePath()));
  final script = p.normalize(p.join(packageRoot, '..', 'sops_secrets', 'decrypt-secrets.sh'));
  return File(script).existsSync() ? script : null;
}

/// Shared `--config` / `--root` handling.
abstract class BaseCommand extends Command<int> {
  BaseCommand() {
    argParser
      ..addOption('root', help: 'Repository root.', defaultsTo: Directory.current.path)
      ..addOption('config', help: 'Deploy config, relative to --root.', defaultsTo: defaultConfigPath);
  }

  String? _rootOverride;

  /// The repository root, or the deploy worktree once one is prepared.
  String get root => _rootOverride ?? argResults!['root'] as String;
  set root(String value) => _rootOverride = value;
  String get configFile => p.join(root, argResults!['config'] as String);

  DeployConfig loadConfig({bool allowPlaceholders = false}) =>
      DeployConfig.load(configFile, allowPlaceholders: allowPlaceholders);

  DeployTarget parseTarget(String value) =>
      DeployTarget.tryParse(value) ??
      (throw UsageException(
        'Unknown target "$value".${DeployTarget.didYouMean(value)}',
        'Targets: ${DeployTarget.values.map((t) => t.name).join(', ')}',
      ));

  void addTargetOptions() {
    argParser
      ..addOption(
        'target',
        abbr: 't',
        allowed: DeployTarget.values.map((t) => t.name),
        mandatory: true,
        help: 'What to ship.',
      )
      ..addOption('flavor', abbr: 'f', help: 'Flavor from the config (default: default_flavor).');
  }

  AppVersion readAppVersion(DeployConfig config) {
    final pubspec = File(p.join(root, config.appDirectory, 'pubspec.yaml'));
    if (!pubspec.existsSync()) {
      throw UsageException('No pubspec.yaml at ${pubspec.path}', usage);
    }
    return readPubspecVersion(pubspec.readAsStringSync());
  }
}

class ValidateCommand extends BaseCommand {
  ValidateCommand() {
    argParser.addFlag(
      'allow-placeholders',
      negatable: false,
      help: 'Accept <FILL_IN> values (for a freshly generated config).',
    );
  }

  @override
  String get name => 'validate';
  @override
  String get description => 'Check .anyhoo/deploy.yaml and list every problem.';

  @override
  Future<int> run() async {
    try {
      final c = loadConfig(allowPlaceholders: argResults!['allow-placeholders'] as bool);
      stdout.writeln(
        'OK: ${c.flavors.length} flavor(s) '
        '(${c.flavors.keys.join(', ')}), '
        '${c.tagDeploys.length} tag deploy(s).',
      );
      return 0;
    } on ConfigException catch (e) {
      stderr.writeln(e);
      return 1;
    }
  }
}

enum RunKind { plan, build, deploy, release }

/// `plan`, `build`, `deploy` and `release` differ only in which phases they
/// run (and `plan` never executes), so they share one implementation.
class RunCommand extends BaseCommand {
  RunCommand(this.kind) {
    addTargetOptions();
    argParser
      ..addOption(
        'tag',
        help:
            'Trigger tag that started this run (v1.2.3, android_v1.2.3+99). '
            'Its version must match pubspec.',
      )
      ..addOption('version', help: 'Override the version. Accepts 1.2.3 or 1.2.3+45.')
      ..addOption('build-number', help: 'Fix the mobile build number instead of resolving it.')
      ..addOption(
        'latest-build',
        help:
            'Pretend this is the latest App Distribution build number '
            '(skips the lookup).',
      )
      ..addOption(
        'run-number',
        defaultsTo: Platform.environment['GITHUB_RUN_NUMBER'] ?? '1',
        help: 'CI run number (build-number fallback).',
      )
      ..addOption('notes', help: 'Release notes text (instead of generated).')
      ..addOption('notes-file', help: 'File with release notes (instead of generated).')
      ..addFlag('json', negatable: false, help: 'Machine-readable output (the plan, or one JSON event per line).')
      ..addFlag('force', negatable: false, help: 'Publish Remote Config even if it was changed in the console.')
      ..addOption(
        'commit',
        help:
            'Commit, branch or tag to deploy from the worktree '
            '(default: HEAD; required under GitButler, where HEAD is the '
            'workspace merge). A branch tip includes the branches it is '
            'stacked on.',
      )
      ..addOption(
        'worktree-dir',
        help:
            'Folder for the deploy worktree '
            '(default: <repo parent>/.anyhoo-worktrees/<repo>).',
      )
      ..addFlag(
        'in-place',
        negatable: false,
        help:
            'Deploy the current directory, uncommitted changes and all, '
            'instead of a clean worktree. Always the case in CI.',
      )
      ..addFlag(
        'firebase-force',
        negatable: false,
        help:
            'Pass --force to the backend `firebase deploy` (lets it delete '
            'functions that are gone from the code).',
      );
    if (kind != RunKind.plan) {
      argParser.addFlag(
        'dry-run',
        negatable: false,
        help:
            'Print the plan (reading real build numbers when possible) '
            'and execute nothing.',
      );
    }
    if (kind == RunKind.deploy) {
      argParser.addOption(
        'manifest',
        defaultsTo: manifestPath,
        help: 'Build manifest from `build`, relative to --root.',
      );
    }
  }

  final RunKind kind;

  @override
  String get name => kind.name;

  @override
  String get description => switch (kind) {
    RunKind.plan => 'Print what a deploy would do. Executes nothing.',
    RunKind.build => 'Prepare and build the artifact; writes a manifest.',
    RunKind.deploy => 'Upload a built artifact (or deploy a backend/remote config) and record it.',
    RunKind.release => 'build + deploy + record in one go.',
  };

  Set<PlanPhase> get _phases => switch (kind) {
    RunKind.plan || RunKind.release => PlanPhase.values.toSet(),
    RunKind.build => {PlanPhase.prepare, PlanPhase.build},
    RunKind.deploy => {PlanPhase.prepare, PlanPhase.deploy, PlanPhase.record},
  };

  bool get _dryRun => kind == RunKind.plan || (argResults!['dry-run'] as bool? ?? false);

  @override
  Future<int> run() async {
    // Before the config is read: it comes from the commit being deployed.
    final checkout = await _prepareCheckout();
    var code = 1;
    try {
      code = await _execute(checkout);
      return code;
    } finally {
      // `build` keeps the worktree for the `deploy` that uploads it; a deploy
      // that went through is done with it. A failed one is kept to look at
      // (the next run replaces it anyway).
      final dir = checkout?.worktreeDir;
      if (code == 0 && dir != null && _phases.contains(PlanPhase.deploy)) {
        await _removeWorktree(checkout!, dir);
      }
    }
  }

  Future<void> _removeWorktree(DeployCheckout checkout, String dir) async {
    try {
      await removeDeployCheckout(
        git: ProcessGitClient(workingDirectory: checkout.mainRepo),
        dir: dir,
      );
      stderr.writeln('Removed the deploy worktree $dir.');
    } on GitException catch (e) {
      stderr.writeln('Warning: could not remove the deploy worktree $dir: $e');
    }
  }

  Future<int> _execute(DeployCheckout? checkout) async {
    final target = parseTarget(argResults!['target'] as String);
    final flavorName = argResults!['flavor'] as String?;
    final json = argResults!['json'] as bool;
    final environment = BuildEnvironment.fromMap(Platform.environment);
    final config = loadConfig();
    final ageKey = checkout == null ? const AgeKeyResolution(provided: true) : _findAgeKey(checkout, config);
    final git = ProcessGitClient(workingDirectory: root);

    TagTrigger? tag;
    final tagText = argResults!['tag'] as String?;
    if (tagText != null) {
      tag = TagTrigger.tryParse(tagText) ?? (throw UsageException('"$tagText" is not a deploy tag.', usage));
    }
    final explicitBuild = int.tryParse(argResults!['build-number'] as String? ?? '');
    final latestOverride = int.tryParse(argResults!['latest-build'] as String? ?? '');
    final runNumber = int.parse(argResults!['run-number'] as String);
    final lookup = AppDistributionLookup(log: stderr.writeln);
    final testflightLookup = AppStoreConnectLookup(log: stderr.writeln);

    Future<DeployRequest> resolve({required bool withBuildNumber}) => resolveRequest(
      config: config,
      root: root,
      target: target,
      flavorName: flavorName,
      git: git,
      environment: environment,
      now: DateTime.now().toUtc(),
      versionOverride: argResults!['version'] as String?,
      tag: tag,
      explicitBuild: explicitBuild,
      latestBuildOverride: latestOverride,
      runNumber: runNumber,
      lookup: lookup,
      testflightLookup: testflightLookup,
      resolveBuildNumber: withBuildNumber,
      firebaseForce: argResults!['firebase-force'] as bool,
    );

    // ---- dry run: show the plan, executing nothing
    if (_dryRun) {
      final serviceAccount = serviceAccountFile(config, root);
      final canResolve =
          latestOverride != null ||
          explicitBuild != null ||
          (target.isTestflight
              ? testflightLookup.hasCredentials
              : serviceAccount != null && File(serviceAccount).existsSync());
      final request = await resolve(withBuildNumber: canResolve);
      final plan = buildPlan(config, request).only(_phases).withCheckout(await _describeCheckout());
      if (json) {
        stdout.writeln(const JsonEncoder.withIndent('  ').convert(plan.toJson()));
      } else {
        final script = findDecryptScript();
        stdout.write(plan.render(tokens: {if (script != null) decryptScriptToken: script}));
        if (target.hasBuildNumber && request.buildNumber == null) {
          stdout.writeln(
            target.isTestflight
                ? '\nThe build number is looked up in App Store Connect at deploy '
                      'time (needs ASC_KEY_ID and ASC_ISSUER_ID), or pass '
                      '--build-number N.'
                : '\nThe build number is resolved from App Distribution '
                      'at deploy time (needs the service account).',
          );
        }
      }
      return 0;
    }

    final emit = json ? jsonReporter() : textReporter();
    emit(
      DeployEvent(
        DeployEventType.log,
        message: checkout == null
            ? 'Deploying the current directory as it is: $root'
            : 'Deploying commit ${checkout.shortCommit} from the worktree '
                  '$root (your current directory is not touched).',
        data: {
          'deployFrom': checkout == null ? 'in-place' : 'worktree',
          'root': root,
          if (checkout != null) 'commit': checkout.commit,
        },
      ),
    );
    final executor = Executor(
      root: root,
      git: git,
      runner: SystemProcessRunner(),
      emit: emit,
      processEnvironment: Platform.environment,
      extraEnvironment: {if (ageKey.keyFile != null) 'SOPS_AGE_KEY_FILE': ageKey.keyFile!},
      decryptScript: findDecryptScript(),
      notesOverride: _notesOverride(),
      force: argResults!['force'] as bool,
    );

    // ---- deploy of an existing build
    DeployManifest? manifest;
    if (kind == RunKind.deploy) {
      manifest = _loadManifest(target, flavorName ?? config.defaultFlavor);
    }

    // Secrets first: the App Distribution lookup needs the service account.
    final first = manifest != null
        ? _requestFromManifest(config, manifest, environment)
        : await resolve(withBuildNumber: false);
    final firstPlan = buildPlan(config, first);
    final decryptSteps = firstPlan.steps.where((s) => s.id == 'decrypt-secrets').toList();
    if (decryptSteps.isNotEmpty) {
      final r = await executor.run(firstPlan, decryptSteps, emitFinished: false);
      if (!r.success) {
        emit(DeployEvent(DeployEventType.finished, status: 'failed', message: '${r.failedStep}: ${r.error}'));
        return 1;
      }
    }

    final request = manifest != null ? first : await resolve(withBuildNumber: true);
    final plan = buildPlan(config, request);
    final steps = plan.only(_phases).steps.where((s) => s.id != 'decrypt-secrets').toList();

    final result = await executor.run(
      plan,
      steps,
      artifact: manifest?.artifact,
      artifactSha256: manifest?.artifactSha256,
    );

    if (result.success && _phases.contains(PlanPhase.build)) {
      _writeManifest(request, result);
    }
    return result.success ? 0 : 1;
  }

  /// Whether this run deploys from a separate worktree: the default for
  /// `build`, `deploy` and `release` on a developer machine. CI already has a
  /// clean checkout, and `plan` / `--dry-run` only read.
  bool get _worktreeMode {
    if (argResults!['in-place'] as bool) return false;
    final env = Platform.environment;
    return env['CI'] != 'true' && env['GITHUB_ACTIONS'] != 'true';
  }

  bool get _wantsWorktree => kind != RunKind.plan && !_dryRun && _worktreeMode;

  /// Where this run would deploy, without creating anything: for `plan` and
  /// `--dry-run`.
  Future<DeployCheckoutPlan> _describeCheckout() async {
    if (!_worktreeMode) return DeployCheckoutPlan.inPlace(root);
    try {
      return await describeDeployCheckout(
        root: root,
        git: ProcessGitClient(workingDirectory: root),
        gitIn: (dir) => ProcessGitClient(workingDirectory: dir),
        ref: argResults!['commit'] as String?,
        worktreeDir: argResults!['worktree-dir'] as String?,
        useExisting: kind == RunKind.deploy,
      );
    } on GitException catch (e) {
      throw UsageException('$e', usage);
    }
  }

  /// Sets up the deploy worktree and points [root] at it. Null when deploying
  /// the current directory.
  Future<DeployCheckout?> _prepareCheckout() async {
    final commit = argResults!['commit'] as String?;
    if (!_wantsWorktree) {
      if (commit != null && !_worktreeMode) {
        throw UsageException(
          '--commit needs a deploy worktree, which is not used here '
          '(--in-place and CI deploy the current directory).',
          usage,
        );
      }
      return null;
    }
    if (kind == RunKind.deploy && commit != null) {
      throw UsageException(
        '`deploy` uploads what `build` made in the worktree; the commit was '
        'chosen then. Pass --commit to `build` or use `release`.',
        usage,
      );
    }
    final DeployCheckout checkout;
    try {
      checkout = await prepareDeployCheckout(
        root: root,
        git: ProcessGitClient(workingDirectory: root),
        gitIn: (dir) => ProcessGitClient(workingDirectory: dir),
        ref: commit,
        worktreeDir: argResults!['worktree-dir'] as String?,
        create: kind != RunKind.deploy,
      );
    } on DeployCheckoutException catch (e) {
      throw UsageException(e.message, usage);
    } on GitException catch (e) {
      throw UsageException('$e', usage);
    }
    for (final w in checkout.warnings) {
      stderr.writeln('Note: $w');
    }
    root = checkout.root;
    return checkout;
  }

  /// Finds the project's age key for a worktree, which has only committed
  /// files. Warns (does not fail) when none is found: sops may still have a
  /// default key file of its own.
  AgeKeyResolution _findAgeKey(DeployCheckout checkout, DeployConfig config) {
    final result = resolveAgeKey(
      root: root,
      mainRepo: checkout.mainRepo,
      project: p.basename(checkout.mainRepo),
      environment: Platform.environment,
      configured: config.secrets.ageKeyFile,
      home: Platform.environment['HOME'],
    );
    if (config.secrets.decrypt && !result.found) {
      stderr.writeln(
        'Warning: no age key found, so decrypting secrets will '
        'probably fail. Looked in:\n  ${result.searched.join('\n  ')}\n'
        'Put the key in one of those, or set secrets.age_key_file in '
        '.anyhoo/deploy.yaml.',
      );
    }
    return result;
  }

  String? _notesOverride() {
    final file = argResults!['notes-file'] as String?;
    if (file != null) return File(p.join(root, file)).readAsStringSync();
    return argResults!['notes'] as String?;
  }

  void _writeManifest(DeployRequest r, ExecutionResult result) {
    final manifest = DeployManifest(
      target: r.target.name,
      flavor: r.flavor.name,
      versionName: r.version.name,
      buildNumber: r.buildNumber?.value,
      buildNumberSource: r.buildNumber?.source,
      commit: r.git.commit,
      branch: r.git.branch,
      dirty: r.git.dirty,
      createdAt: r.now,
      toolVersion: anyhooDeployVersion,
      artifact: result.artifact,
      artifactSha256: result.artifactSha256,
      warning: r.buildNumber?.warning,
    );
    final file = File(p.join(root, manifestPath));
    file.parent.createSync(recursive: true);
    file.writeAsStringSync('${manifest.encode()}\n');
  }

  DeployManifest? _loadManifest(DeployTarget target, String flavor) {
    final file = File(p.join(root, argResults!['manifest'] as String));
    if (!file.existsSync()) {
      if (target == DeployTarget.backend || target == DeployTarget.remoteconfig) {
        return null; // nothing to build; deploy straight from the tree
      }
      throw StateError(
        'No build manifest at ${file.path}. Run '
        '`anyhoo_deploy build` first, or use `release` to do both.',
      );
    }
    final m = DeployManifest.decode(file.readAsStringSync());
    if (m.target != target.name || m.flavor != flavor) {
      throw StateError(
        'The manifest is for ${m.target}/${m.flavor}, not '
        '${target.name}/$flavor.',
      );
    }
    final artifact = m.artifact;
    if (artifact != null) {
      if (FileSystemEntity.typeSync(artifact) == FileSystemEntityType.notFound) {
        throw StateError('The built artifact $artifact no longer exists.');
      }
      final sha = m.artifactSha256;
      if (sha != null && File(artifact).existsSync()) {
        // Same bytes as the build produced, or refuse to ship it.
        final actual = _sha256Sync(artifact);
        if (actual != sha) {
          throw StateError(
            'The artifact changed since it was built '
            '(sha256 mismatch). Build again.',
          );
        }
      }
    }
    return m;
  }

  String _sha256Sync(String path) => sha256OfFileSync(path);

  DeployRequest _requestFromManifest(DeployConfig config, DeployManifest m, BuildEnvironment env) {
    final number = m.buildNumber;
    return DeployRequest(
      target: DeployTarget.tryParse(m.target)!,
      flavor: config.flavor(m.flavor),
      version: AppVersion.parse(m.versionName),
      buildNumber: number == null
          ? null
          : BuildNumber(number, m.buildNumberSource ?? BuildNumberSource.explicit, warning: m.warning),
      git: GitInfo(commit: m.commit, branch: m.branch, dirty: m.dirty),
      now: m.createdAt,
      environment: env,
    );
  }
}

class VersionCommand extends BaseCommand {
  VersionCommand() {
    argParser.addOption('bump', allowed: BumpKind.values.map((k) => k.name), help: 'Bump the version in pubspec.yaml.');
  }

  @override
  String get name => 'version';
  @override
  String get description => 'Show the pubspec version, or bump it (major/minor/patch).';

  @override
  Future<int> run() async {
    final config = loadConfig();
    final pubspec = File(p.join(root, config.appDirectory, 'pubspec.yaml'));
    final current = readAppVersion(config);
    final bump = argResults!['bump'] as String?;
    if (bump == null) {
      stdout.writeln(current);
      return 0;
    }
    final next = current.bump(BumpKind.values.byName(bump));
    pubspec.writeAsStringSync(writePubspecVersion(pubspec.readAsStringSync(), next));
    stdout.writeln('$current → $next (${pubspec.path})');
    return 0;
  }
}

class NotesCommand extends BaseCommand {
  NotesCommand() {
    addTargetOptions();
    argParser
      ..addOption('ref', defaultsTo: 'HEAD', help: 'Commit to describe.')
      ..addOption('max-chars', help: 'Truncate to this many characters (App Distribution limit).');
  }

  @override
  String get name => 'notes';
  @override
  String get description => 'Release notes: changes since the last deploy of a target + flavor.';

  @override
  Future<int> run() async {
    final config = loadConfig();
    final notes = await generateReleaseNotes(
      ProcessGitClient(workingDirectory: root),
      target: parseTarget(argResults!['target'] as String),
      flavor: config.flavor(argResults!['flavor'] as String?).name,
      ref: argResults!['ref'] as String,
    );
    stderr.writeln(
      notes.sinceTag == null
          ? 'No earlier deploy found; showing the latest commits.'
          : 'Since ${notes.sinceTag} (${notes.sinceCommit!.substring(0, 7)}).',
    );
    stdout.writeln(notes.toMarkdown(maxChars: int.tryParse(argResults!['max-chars'] as String? ?? '')));
    return 0;
  }
}

class TagCommand extends BaseCommand {
  @override
  String get name => 'tag';
  @override
  String get description => 'Explain what a trigger tag (v1.2.3, android_v1.2.3, ...) would deploy.';
  @override
  String get invocation => '${super.invocation} <tag>';

  @override
  Future<int> run() async {
    final rest = argResults!.rest;
    if (rest.length != 1) throw UsageException('Pass exactly one tag.', usage);
    final trigger = TagTrigger.tryParse(rest.single);
    if (trigger == null) {
      stderr.writeln('"${rest.single}" is not a deploy tag; it would deploy nothing.');
      return 1;
    }
    final deploys = trigger.deploymentsFor(loadConfig());
    stdout.writeln(
      'Version ${trigger.version.name}'
      '${trigger.version.build == null ? '' : ', build ${trigger.version.build}'}:',
    );
    for (final d in deploys) {
      stdout.writeln('  - $d');
    }
    return 0;
  }
}

/// Emits the GitHub Actions job matrix, so workflow inputs never need a slot
/// per flavor.
class MatrixCommand extends BaseCommand {
  MatrixCommand() {
    argParser
      ..addOption('tag', help: 'Trigger tag; deploys what it selects.')
      ..addOption('targets', help: 'Comma-separated targets (when not using --tag).')
      ..addOption('flavor', abbr: 'f', help: 'Flavor (default: default_flavor).')
      ..addFlag('github-output', negatable: false, help: r'Also append matrix=<json> to $GITHUB_OUTPUT.');
  }

  @override
  String get name => 'matrix';
  @override
  String get description => 'Print a GitHub Actions matrix ({"include":[...]}) for a tag or targets.';

  @override
  Future<int> run() async {
    final config = loadConfig();
    final deploys = <TagDeploy>[];
    final tagText = argResults!['tag'] as String?;
    final targetsText = argResults!['targets'] as String?;
    if (tagText != null) {
      final t = TagTrigger.tryParse(tagText) ?? (throw UsageException('"$tagText" is not a deploy tag.', usage));
      deploys.addAll(t.deploymentsFor(config));
    } else if (targetsText != null) {
      final flavor = config.flavor(argResults!['flavor'] as String?);
      for (final raw in targetsText.split(',')) {
        final t = parseTarget(raw.trim());
        if (!flavor.supports(t)) {
          throw StateError("Flavor '${flavor.name}' has no ${t.name} section.");
        }
        deploys.add(TagDeploy(t, flavor.name));
      }
    } else {
      throw UsageException('Pass --tag or --targets.', usage);
    }
    final matrix = {
      'include': [
        for (final d in deploys)
          {
            'target': d.target.name,
            'flavor': d.flavor,
            'runner': d.target == DeployTarget.ios || d.target == DeployTarget.testflight
                ? 'macos-latest'
                : 'ubuntu-latest',
            if (config.flutterVersion != null) 'flutter_version': config.flutterVersion,
            'flutter_channel': config.flutterChannel,
            'java': d.target == DeployTarget.android,
            'node': d.target == DeployTarget.backend,
          },
      ],
    };
    final text = jsonEncode(matrix);
    stdout.writeln(text);
    final out = Platform.environment['GITHUB_OUTPUT'];
    if (argResults!['github-output'] as bool && out != null) {
      File(out).writeAsStringSync('matrix=$text\n', mode: FileMode.append);
    }
    return 0;
  }
}

CommandRunner<int> buildRunner() =>
    CommandRunner<int>('anyhoo_deploy', 'Build, deploy and record Anyhoo apps ($anyhooDeployVersion).')
      ..addCommand(ValidateCommand())
      ..addCommand(RunCommand(RunKind.plan))
      ..addCommand(RunCommand(RunKind.build))
      ..addCommand(RunCommand(RunKind.deploy))
      ..addCommand(RunCommand(RunKind.release))
      ..addCommand(VersionCommand())
      ..addCommand(NotesCommand())
      ..addCommand(TagCommand())
      ..addCommand(MatrixCommand());
