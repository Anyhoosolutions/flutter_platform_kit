import 'dart:io';

import 'package:yaml/yaml.dart';

import '../version/tool_version.dart';
import 'config_issue.dart';
import 'config_reader.dart';
import 'target.dart';

/// Default location, relative to the repository root.
const String defaultConfigPath = '.anyhoo/deploy.yaml';

class AndroidConfig {
  const AndroidConfig({
    required this.firebaseAppId,
    this.flavor,
    this.buildArgs = const [],
    this.distributionGroups = const [],
  });

  final String firebaseAppId;

  /// Gradle product flavor; null builds without `--flavor`.
  final String? flavor;
  final List<String> buildArgs;
  final List<String> distributionGroups;
}

class IosConfig {
  const IosConfig({
    required this.firebaseAppId,
    this.flavor,
    this.exportMethod = 'ad-hoc',
    this.buildArgs = const [],
    this.distributionGroups = const [],
  });

  final String firebaseAppId;
  final String? flavor;
  final String exportMethod;
  final List<String> buildArgs;
  final List<String> distributionGroups;
}

class TestflightConfig {
  const TestflightConfig({
    required this.bundleId,
    required this.exportOptionsPlist,
    this.flavor,
    this.buildEnv = const {},
    this.buildArgs = const [],
  });

  /// App bundle id, used to look up the latest TestFlight build number.
  final String bundleId;

  /// `--export-options-plist`, relative to the app directory.
  final String exportOptionsPlist;
  final String? flavor;

  /// Extra environment for the build (from `KEY=value` entries), e.g. to make
  /// the Xcode project pick its App Store provisioning profiles.
  final Map<String, String> buildEnv;
  final List<String> buildArgs;
}

class MacosTestflightConfig {
  const MacosTestflightConfig({
    required this.bundleId,
    required this.exportOptionsPlist,
    this.flavor,
    this.scheme,
    this.configuration = defaultMacosTestflightConfiguration,
    this.buildArgs = const [],
  });

  /// App bundle id, used to look up the latest TestFlight build number.
  final String bundleId;

  /// `-exportOptionsPlist`, relative to the app directory.
  final String exportOptionsPlist;

  /// Flutter `--flavor` for the build step.
  final String? flavor;

  /// Xcode scheme to archive; defaults to [flavor], else `Runner`.
  final String? scheme;

  /// Xcode build configuration to archive.
  final String configuration;
  final List<String> buildArgs;

  String get archiveScheme => scheme ?? flavor ?? 'Runner';
}

const String defaultMacosTestflightConfiguration = 'Release';

class MacosConfig {
  const MacosConfig({
    this.flavor,
    this.installDir = defaultMacosInstallDir,
    this.buildArgs = const [],
  });

  /// Xcode scheme / build-configuration suffix; null builds without
  /// `--flavor`. Give each flavor its own bundle id and product name there so
  /// they install side by side.
  final String? flavor;

  /// Where the built `.app` is copied; an existing copy is replaced.
  final String installDir;
  final List<String> buildArgs;
}

const String defaultMacosInstallDir = '/Applications';

class WebConfig {
  const WebConfig({required this.hostingTarget, this.buildArgs = const []});

  /// Firebase Hosting target name (see `.firebaserc` / `firebase.json`).
  final String hostingTarget;
  final List<String> buildArgs;
}

class RemoteConfigSettings {
  const RemoteConfigSettings({this.template = defaultRemoteConfigTemplate});

  /// Template file to publish, relative to the repo root. Give each flavor its
  /// own (`remoteconfig.staging.json`) when environments differ.
  final String template;
}

const String defaultRemoteConfigTemplate = 'remoteconfig.template.json';

class FlavorConfig {
  const FlavorConfig({
    required this.name,
    required this.targetFile,
    required this.firebaseProjectId,
    this.description,
    this.dartDefineFile,
    this.android,
    this.ios,
    this.testflight,
    this.macosTestflight,
    this.macos,
    this.web,
    this.remoteConfig,
  });

  final String name;
  final String? description;

  /// Flutter entrypoint (`-t`), relative to the app directory.
  final String targetFile;

  /// `--dart-define-from-file`, relative to the app directory.
  final String? dartDefineFile;

  /// Firebase project this flavor deploys to.
  final String firebaseProjectId;
  final AndroidConfig? android;
  final IosConfig? ios;
  final TestflightConfig? testflight;
  final MacosTestflightConfig? macosTestflight;
  final MacosConfig? macos;
  final WebConfig? web;
  final RemoteConfigSettings? remoteConfig;

  bool supports(DeployTarget target) => switch (target) {
        DeployTarget.android => android != null,
        DeployTarget.ios => ios != null,
        DeployTarget.testflight => testflight != null,
        DeployTarget.macosTestflight => macosTestflight != null,
        DeployTarget.macos => macos != null,
        DeployTarget.web => web != null,
        DeployTarget.remoteconfig => remoteConfig != null,
        // Project-level targets exist for every flavor's Firebase project.
        DeployTarget.backend || DeployTarget.widgetbook => true,
      };
}

/// One Firebase Functions codebase (a `functions[].source` in firebase.json).
class FunctionsCodebase {
  const FunctionsCodebase({required this.path, this.install, this.build});

  /// Directory relative to the repo root.
  final String path;

  /// Shell command run in [path] before deploying (e.g. `npm ci`).
  final String? install;
  final String? build;
}

class BackendConfig {
  const BackendConfig({
    this.products = const ['functions', 'firestore', 'storage'],
    this.experiments = const [],
    this.functions = const [],
    this.stampFile,
  });

  /// `firebase deploy --only` products.
  final List<String> products;

  /// Firebase CLI experiments to enable first, e.g. `dartfunctions` for a Dart
  /// functions codebase. They are per-machine CLI settings, so a fresh CI
  /// runner does not have them.
  final List<String> experiments;
  final List<FunctionsCodebase> functions;

  /// A Dart file (relative to the repo root) the deploy overwrites with the
  /// version stamp just before `firebase deploy` and restores with git after.
  /// For backends that cannot take `--dart-define`, e.g. Dart functions.
  final String? stampFile;
}

class WidgetbookConfig {
  const WidgetbookConfig({
    this.directory = 'widgetbook',
    required this.hostingTarget,
  });

  final String directory;
  final String hostingTarget;
}

/// One `target:flavor` pair that a version tag deploys.
class TagDeploy {
  const TagDeploy(this.target, this.flavor);

  final DeployTarget target;
  final String flavor;

  @override
  String toString() => '${target.name}:$flavor';

  @override
  bool operator ==(Object other) =>
      other is TagDeploy && other.target == target && other.flavor == flavor;

  @override
  int get hashCode => Object.hash(target, flavor);
}

class SecretsConfig {
  const SecretsConfig({
    this.serviceAccountPath,
    this.decrypt = false,
    this.configFile = defaultSecretsConfigFile,
    this.ageKeyFile,
  });

  /// Where the decrypted Firebase deploy service account lands, relative to
  /// the repo root. Exported as GOOGLE_APPLICATION_CREDENTIALS when deploying.
  final String? serviceAccountPath;

  /// Decrypt SOPS secrets before building, using the kit's shared
  /// `sops_secrets/decrypt-secrets.sh` (no copy in the repo).
  final bool decrypt;

  /// Which files to decrypt (`|file|dir|tags|` lines), relative to the repo root.
  final String configFile;

  /// Where this project's age private key lives when it is not in the repo,
  /// e.g. `~/.config/anyhoo/myproject-age-key.txt`. `~` and paths relative to
  /// the main checkout work. Used when deploying from a worktree.
  final String? ageKeyFile;
}

const String defaultSecretsConfigFile = 'scripts/secrets-config.txt';

/// Parsed `.anyhoo/deploy.yaml`.
class DeployConfig {
  const DeployConfig({
    required this.schemaVersion,
    required this.appDirectory,
    required this.flavors,
    required this.defaultFlavor,
    required this.tagDeploys,
    this.flutterVersion,
    this.flutterChannel = 'stable',
    this.pubGet = true,
    this.beforeBuild = const [],
    this.githubDeployments = true,
    this.backend,
    this.widgetbook,
    this.secrets = const SecretsConfig(),
  });

  final int schemaVersion;

  /// Flutter app directory relative to the repo root.
  final String appDirectory;
  final String? flutterVersion;
  final String flutterChannel;

  /// Run `flutter pub get` at the repo root before building.
  final bool pubGet;

  /// Shell commands run at the repo root before a Flutter build (after pub
  /// get). For code generation or legacy version stamping.
  final List<String> beforeBuild;

  /// Also record each deploy as a GitHub Deployment (needs the `gh` CLI
  /// logged in, or `GH_TOKEN` in CI). A failure to do so only warns.
  final bool githubDeployments;
  final Map<String, FlavorConfig> flavors;
  final String defaultFlavor;
  final BackendConfig? backend;
  final WidgetbookConfig? widgetbook;
  final SecretsConfig secrets;

  /// What a plain `v1.2.3` tag deploys.
  final List<TagDeploy> tagDeploys;

  FlavorConfig flavor(String? name) {
    final key = (name == null || name.isEmpty) ? defaultFlavor : name;
    final found = flavors[key];
    if (found == null) {
      throw ArgumentError(
          "Unknown flavor '$key'. Available: ${flavors.keys.join(', ')}");
    }
    return found;
  }

  /// Reads and validates [path]. Throws [ConfigException] listing every issue.
  static DeployConfig load(String path, {bool allowPlaceholders = false}) {
    final file = File(path);
    if (!file.existsSync()) {
      throw ConfigException([ConfigIssue('', 'file not found: $path')]);
    }
    return parse(file.readAsStringSync(), allowPlaceholders: allowPlaceholders);
  }

  /// Parses YAML text. Exposed for tests and for callers that already hold the
  /// file contents (the GUI).
  static DeployConfig parse(String yamlText, {bool allowPlaceholders = false}) {
    final Object? doc;
    try {
      doc = loadYaml(yamlText);
    } on YamlException catch (e) {
      throw ConfigException([ConfigIssue('', 'not valid YAML: ${e.message}')]);
    }
    final issues = <ConfigIssue>[];
    final root =
        ConfigReader('', doc, issues, allowPlaceholders: allowPlaceholders);

    final schema = root.integer('schema_version', required: true);
    if (schema != null && schema != supportedSchemaVersion) {
      issues.add(ConfigIssue('schema_version',
          'is $schema but this tool understands $supportedSchemaVersion; upgrade anyhoo_deploy'));
    }
    final appDirectory = root.string('app_directory', fallback: '.')!;

    String? flutterVersion;
    var flutterChannel = 'stable';
    var pubGet = true;
    final flutter = root.map('flutter');
    if (flutter != null) {
      flutterVersion = flutter.string('version');
      flutterChannel = flutter.string('channel', fallback: 'stable')!;
      pubGet = flutter.boolean('pub_get', fallback: true);
      flutter.finish();
    }
    final beforeBuild = root.stringList('before_build');
    final githubDeployments =
        root.boolean('github_deployments', fallback: true);

    final secretsReader = root.map('secrets');
    var secrets = const SecretsConfig();
    if (secretsReader != null) {
      secrets = SecretsConfig(
        serviceAccountPath: secretsReader.string('service_account_path'),
        decrypt: secretsReader.boolean('decrypt', fallback: true),
        configFile: secretsReader.string('config_file',
            fallback: defaultSecretsConfigFile)!,
        ageKeyFile: secretsReader.string('age_key_file'),
      );
      secretsReader.finish();
    }

    final flavors = <String, FlavorConfig>{};
    final flavorsReader = root.map('flavors', required: true);
    if (flavorsReader != null) {
      for (final name in flavorsReader.keys.toList()) {
        final f = _readFlavor(name, flavorsReader.map(name), issues);
        if (f != null) flavors[name] = f;
      }
      if (flavorsReader.isEmpty) {
        issues.add(const ConfigIssue('flavors', 'define at least one flavor'));
      }
    }

    final defaultFlavor = root.string('default_flavor') ??
        (flavors.isEmpty ? '' : flavors.keys.first);
    if (flavors.isNotEmpty && !flavors.containsKey(defaultFlavor)) {
      issues.add(ConfigIssue('default_flavor',
          "'$defaultFlavor' is not one of: ${flavors.keys.join(', ')}"));
    }

    BackendConfig? backend;
    final backendReader = root.map('backend', presentIfEmpty: true);
    if (backendReader != null) {
      final products = backendReader.stringList('products');
      final codebases = <FunctionsCodebase>[];
      for (final f in backendReader.mapList('functions')) {
        final path = f.string('path', required: true);
        final install = f.string('install');
        final build = f.string('build');
        f.finish();
        if (path != null) {
          codebases.add(
              FunctionsCodebase(path: path, install: install, build: build));
        }
      }
      backend = BackendConfig(
        products: products.isEmpty
            ? const ['functions', 'firestore', 'storage']
            : products,
        experiments: backendReader.stringList('experiments'),
        functions: codebases,
        stampFile: backendReader.string('stamp_file'),
      );
      backendReader.finish();
    }

    WidgetbookConfig? widgetbook;
    final wbReader = root.map('widgetbook');
    if (wbReader != null) {
      final hosting = wbReader.string('hosting_target', required: true);
      widgetbook = WidgetbookConfig(
        directory: wbReader.string('directory', fallback: 'widgetbook')!,
        hostingTarget: hosting ?? '',
      );
      wbReader.finish();
    }

    final tagDeploys = <TagDeploy>[];
    for (final raw in root.stringList('tag_deploys')) {
      final parts = raw.split(':');
      final target = parts.length == 2 ? DeployTarget.tryParse(parts[0]) : null;
      if (target == null || parts[1].isEmpty) {
        issues.add(ConfigIssue(
            'tag_deploys',
            "'$raw' must look like 'android:prod' (target:flavor)."
                '${parts.length == 2 ? DeployTarget.didYouMean(parts[0]) : ''}'));
        continue;
      }
      final flavor = flavors[parts[1]];
      if (flavors.isNotEmpty && flavor == null) {
        issues.add(ConfigIssue(
            'tag_deploys', "'$raw' names unknown flavor '${parts[1]}'"));
        continue;
      }
      if (target == DeployTarget.testflight) {
        issues.add(ConfigIssue('tag_deploys',
            "'$raw': testflight is local only for now. Run `anyhoo_deploy release -t testflight --build-number N` on a Mac."));
        continue;
      }
      if (target == DeployTarget.macosTestflight) {
        issues.add(ConfigIssue('tag_deploys',
            "'$raw': macosTestflight is local only for now. Run `anyhoo_deploy release -t macosTestflight` on a Mac."));
        continue;
      }
      if (target == DeployTarget.macos) {
        issues.add(ConfigIssue('tag_deploys',
            "'$raw': macos installs onto the machine running the tool, so it cannot be a tag deploy. Run `anyhoo_deploy release -t macos` locally."));
        continue;
      }
      if (flavor != null && !flavor.supports(target)) {
        issues.add(ConfigIssue('tag_deploys',
            "'$raw': flavor '${flavor.name}' has no ${target.name} section"));
        continue;
      }
      if (target == DeployTarget.backend && backend == null) {
        issues
            .add(ConfigIssue('tag_deploys', "'$raw' needs a backend: section"));
        continue;
      }
      if (target == DeployTarget.widgetbook && widgetbook == null) {
        issues.add(
            ConfigIssue('tag_deploys', "'$raw' needs a widgetbook: section"));
        continue;
      }
      tagDeploys.add(TagDeploy(target, parts[1]));
    }

    root.finish();
    if (issues.isNotEmpty) throw ConfigException(issues);

    return DeployConfig(
      schemaVersion: schema!,
      appDirectory: appDirectory,
      flutterVersion: flutterVersion,
      flutterChannel: flutterChannel,
      pubGet: pubGet,
      beforeBuild: beforeBuild,
      githubDeployments: githubDeployments,
      flavors: flavors,
      defaultFlavor: defaultFlavor,
      backend: backend,
      widgetbook: widgetbook,
      secrets: secrets,
      tagDeploys: tagDeploys,
    );
  }

  static FlavorConfig? _readFlavor(
      String name, ConfigReader? r, List<ConfigIssue> issues) {
    if (r == null) {
      issues.add(ConfigIssue('flavors.$name', 'expected a mapping'));
      return null;
    }
    final targetFile = r.string('target_file', required: true);
    final projectId = r.string('firebase_project_id', required: true);
    final description = r.string('description');
    final defineFile = r.string('dart_define_file');

    AndroidConfig? android;
    final a = r.map('android');
    if (a != null) {
      final id = a.string('firebase_app_id', required: true);
      android = AndroidConfig(
        firebaseAppId: id ?? '',
        flavor: a.string('flavor'),
        buildArgs: a.stringList('build_args'),
        distributionGroups: a.stringList('distribution_groups'),
      );
      a.finish();
    }

    IosConfig? ios;
    final i = r.map('ios');
    if (i != null) {
      final id = i.string('firebase_app_id', required: true);
      ios = IosConfig(
        firebaseAppId: id ?? '',
        flavor: i.string('flavor'),
        exportMethod: i.string('export_method', fallback: 'ad-hoc')!,
        buildArgs: i.stringList('build_args'),
        distributionGroups: i.stringList('distribution_groups'),
      );
      i.finish();
    }

    TestflightConfig? testflight;
    final tf = r.map('testflight');
    if (tf != null) {
      final bundleId = tf.string('bundle_id', required: true);
      final plist = tf.string('export_options_plist', required: true);
      final env = <String, String>{};
      for (final entry in tf.stringList('build_env')) {
        final eq = entry.indexOf('=');
        if (eq <= 0) {
          issues.add(ConfigIssue('flavors.$name.testflight.build_env',
              "'$entry' must look like KEY=value."));
          continue;
        }
        env[entry.substring(0, eq)] = entry.substring(eq + 1);
      }
      testflight = TestflightConfig(
        bundleId: bundleId ?? '',
        exportOptionsPlist: plist ?? '',
        flavor: tf.string('flavor'),
        buildEnv: env,
        buildArgs: tf.stringList('build_args'),
      );
      tf.finish();
    }

    MacosTestflightConfig? macosTestflight;
    final mt = r.map('macos_testflight');
    if (mt != null) {
      final bundleId = mt.string('bundle_id', required: true);
      final plist = mt.string('export_options_plist', required: true);
      macosTestflight = MacosTestflightConfig(
        bundleId: bundleId ?? '',
        exportOptionsPlist: plist ?? '',
        flavor: mt.string('flavor'),
        scheme: mt.string('scheme'),
        configuration: mt.string('configuration',
            fallback: defaultMacosTestflightConfiguration)!,
        buildArgs: mt.stringList('build_args'),
      );
      mt.finish();
    }

    MacosConfig? macos;
    final m = r.map('macos', presentIfEmpty: true);
    if (m != null) {
      macos = MacosConfig(
        flavor: m.string('flavor'),
        installDir: m.string('install_dir', fallback: defaultMacosInstallDir)!,
        buildArgs: m.stringList('build_args'),
      );
      m.finish();
    }

    WebConfig? web;
    final w = r.map('web');
    if (w != null) {
      final hosting = w.string('hosting_target', required: true);
      web = WebConfig(
        hostingTarget: hosting ?? '',
        buildArgs: w.stringList('build_args'),
      );
      w.finish();
    }
    RemoteConfigSettings? remoteConfig;
    final rc = r.map('remoteconfig', presentIfEmpty: true);
    if (rc != null) {
      remoteConfig = RemoteConfigSettings(
          template:
              rc.string('template', fallback: defaultRemoteConfigTemplate)!);
      rc.finish();
    }
    r.finish();

    if (targetFile == null || projectId == null) return null;
    return FlavorConfig(
      name: name,
      description: description,
      targetFile: targetFile,
      dartDefineFile: defineFile,
      firebaseProjectId: projectId,
      android: android,
      ios: ios,
      testflight: testflight,
      macosTestflight: macosTestflight,
      macos: macos,
      web: web,
      remoteConfig: remoteConfig,
    );
  }
}
