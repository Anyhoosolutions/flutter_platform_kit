import 'dart:convert';
import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:path/path.dart' as p;

import '../config/config_issue.dart';
import '../config/deploy_config.dart';
import '../config/target.dart';
import '../git/git_client.dart';
import '../plan/plan.dart';
import '../release/release_notes.dart';
import '../release/tag_trigger.dart';
import '../version/app_version.dart';
import '../version/build_number.dart';
import '../version/tool_version.dart';

/// Shared `--config` / `--root` handling.
abstract class BaseCommand extends Command<int> {
  BaseCommand() {
    argParser
      ..addOption('root',
          help: 'Repository root.', defaultsTo: Directory.current.path)
      ..addOption('config',
          help: 'Deploy config, relative to --root.',
          defaultsTo: defaultConfigPath);
  }

  String get root => argResults!['root'] as String;
  String get configFile => p.join(root, argResults!['config'] as String);

  DeployConfig loadConfig({bool allowPlaceholders = false}) =>
      DeployConfig.load(configFile, allowPlaceholders: allowPlaceholders);

  DeployTarget parseTarget(String value) =>
      DeployTarget.tryParse(value) ??
      (throw UsageException('Unknown target "$value".',
          'Targets: ${DeployTarget.values.map((t) => t.name).join(', ')}'));

  void addTargetOptions() {
    argParser
      ..addOption('target',
          abbr: 't',
          allowed: DeployTarget.values.map((t) => t.name),
          mandatory: true,
          help: 'What to ship.')
      ..addOption('flavor',
          abbr: 'f', help: 'Flavor from the config (default: default_flavor).');
  }

  /// Pubspec of the Flutter app, which is the source of the semver.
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
    argParser.addFlag('allow-placeholders',
        negatable: false,
        help: 'Accept <FILL_IN> values (for a freshly generated config).');
  }

  @override
  String get name => 'validate';
  @override
  String get description => 'Check .anyhoo/deploy.yaml and list every problem.';

  @override
  Future<int> run() async {
    try {
      final c = loadConfig(
          allowPlaceholders: argResults!['allow-placeholders'] as bool);
      stdout.writeln('OK: ${c.flavors.length} flavor(s) '
          '(${c.flavors.keys.join(', ')}), '
          '${c.tagDeploys.length} tag deploy(s).');
      return 0;
    } on ConfigException catch (e) {
      stderr.writeln(e);
      return 1;
    }
  }
}

class PlanCommand extends BaseCommand {
  PlanCommand() {
    addTargetOptions();
    argParser
      ..addOption('version',
          help:
              'Override the version (default: pubspec). Accepts 1.2.3 or 1.2.3+45.')
      ..addOption('build-number',
          help: 'Fix the mobile build number instead of resolving it.')
      ..addOption('latest-build',
          help: 'Latest build number already in App Distribution. '
              'Until the App Distribution lookup lands, pass it to see '
              'how the build number would resolve.')
      ..addOption('run-number',
          defaultsTo: '1', help: 'CI run number (build-number fallback).')
      ..addFlag('json', negatable: false, help: 'Machine-readable output.');
  }

  @override
  String get name => 'plan';
  @override
  String get description =>
      'Print what a deploy would do. Executes nothing (always a dry run).';

  @override
  Future<int> run() async {
    final config = loadConfig();
    final target = parseTarget(argResults!['target'] as String);
    final flavor = config.flavor(argResults!['flavor'] as String?);

    final pubspecVersion = readAppVersion(config);
    var version = pubspecVersion;
    final override = argResults!['version'] as String?;
    if (override != null) version = AppVersion.parse(override);

    final git = ProcessGitClient(workingDirectory: root);
    final info = await readGitInfo(git);

    BuildNumber? build;
    if (target.hasBuildNumber) {
      // The pubspec's own +N is only a floor, never an explicit request.
      final explicit =
          int.tryParse(argResults!['build-number'] as String? ?? '') ??
              (override != null ? version.build : null);
      final latest = int.tryParse(argResults!['latest-build'] as String? ?? '');
      if (explicit != null || latest != null) {
        build = resolveMobileBuildNumber(
          pubspecBuild: pubspecVersion.build ?? 0,
          latestRemote: latest,
          explicit: explicit,
          runNumber: int.parse(argResults!['run-number'] as String),
        );
      }
    }

    final plan = buildPlan(
      config,
      DeployRequest(
        target: target,
        flavor: flavor,
        version: version,
        buildNumber: build,
        git: info,
        now: DateTime.now().toUtc(),
      ),
    );
    if (argResults!['json'] as bool) {
      stdout.writeln(const JsonEncoder.withIndent('  ').convert(plan.toJson()));
    } else {
      stdout.write(plan.render());
    }
    return 0;
  }
}

class VersionCommand extends BaseCommand {
  VersionCommand() {
    argParser.addOption('bump',
        allowed: BumpKind.values.map((k) => k.name),
        help: 'Bump the version in pubspec.yaml.');
  }

  @override
  String get name => 'version';
  @override
  String get description =>
      'Show the pubspec version, or bump it (major/minor/patch).';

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
    pubspec.writeAsStringSync(
        writePubspecVersion(pubspec.readAsStringSync(), next));
    stdout.writeln('$current → $next (${pubspec.path})');
    return 0;
  }
}

class NotesCommand extends BaseCommand {
  NotesCommand() {
    addTargetOptions();
    argParser
      ..addOption('ref', defaultsTo: 'HEAD', help: 'Commit to describe.')
      ..addOption('max-chars',
          help: 'Truncate to this many characters (App Distribution limit).');
  }

  @override
  String get name => 'notes';
  @override
  String get description =>
      'Release notes: changes since the last deploy of a target + flavor.';

  @override
  Future<int> run() async {
    final config = loadConfig();
    final notes = await generateReleaseNotes(
      ProcessGitClient(workingDirectory: root),
      target: parseTarget(argResults!['target'] as String),
      flavor: config.flavor(argResults!['flavor'] as String?).name,
      ref: argResults!['ref'] as String,
    );
    stderr.writeln(notes.sinceTag == null
        ? 'No earlier deploy found; showing the latest commits.'
        : 'Since ${notes.sinceTag} (${notes.sinceCommit!.substring(0, 7)}).');
    stdout.writeln(notes.toMarkdown(
        maxChars: int.tryParse(argResults!['max-chars'] as String? ?? '')));
    return 0;
  }
}

class TagCommand extends BaseCommand {
  @override
  String get name => 'tag';
  @override
  String get description =>
      'Explain what a trigger tag (v1.2.3, android_v1.2.3, ...) would deploy.';
  @override
  String get invocation => '${super.invocation} <tag>';

  @override
  Future<int> run() async {
    final rest = argResults!.rest;
    if (rest.length != 1) throw UsageException('Pass exactly one tag.', usage);
    final trigger = TagTrigger.tryParse(rest.single);
    if (trigger == null) {
      stderr.writeln(
          '"${rest.single}" is not a deploy tag; it would deploy nothing.');
      return 1;
    }
    final deploys = trigger.deploymentsFor(loadConfig());
    stdout.writeln('Version ${trigger.version.name}'
        '${trigger.version.build == null ? '' : ', build ${trigger.version.build}'}:');
    for (final d in deploys) {
      stdout.writeln('  - $d');
    }
    return 0;
  }
}

CommandRunner<int> buildRunner() => CommandRunner<int>('anyhoo_deploy',
    'Build, deploy and record Anyhoo apps ($anyhooDeployVersion).')
  ..addCommand(ValidateCommand())
  ..addCommand(PlanCommand())
  ..addCommand(VersionCommand())
  ..addCommand(NotesCommand())
  ..addCommand(TagCommand());
