import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:yaml/yaml.dart';

import 'context.dart';

const projectConfigPath = '.anyhoo/project.yaml';

/// Ports firebase-tools uses when `firebase.json` names none.
const _defaultPorts = {
  'ui': 4000,
  'hub': 4400,
  'functions': 5001,
  'firestore': 8080,
  'auth': 9099,
  'storage': 9199,
  'hosting': 5000,
  'pubsub': 8085,
};

class EmulatorConfig {
  EmulatorConfig({
    required this.projectId,
    required this.region,
    required this.javaVersion,
    required this.environment,
    required this.functions,
    required this.envFiles,
    required this.firebaseTools,
  });

  final String projectId;
  final String region;
  final String? javaVersion;

  /// Plain environment variables for the emulators.
  final Map<String, String> environment;

  /// Environment variable name to function name; each becomes its local URL.
  final Map<String, String> functions;

  /// File to the variables written into it before the emulators start, for
  /// code that reads an env file instead of the environment.
  final Map<String, List<String>> envFiles;

  /// Run this firebase-tools version through npx instead of the installed one.
  final String? firebaseTools;
}

/// A project on disk: `.anyhoo/project.yaml` plus what can be read from
/// `firebase.json` and `.anyhoo/deploy.yaml`.
class Project {
  Project({
    required this.root,
    required this.appDirectory,
    required this.emulator,
    required this.goldensDirectory,
    required this.goldensTags,
    required this.urls,
    required this.browserProfile,
    required this.firebaseProjects,
    required this.defaultFlavor,
    required this.ports,
    required this.runTarget,
    required this.devices,
    required this.tests,
    required this.commands,
  });

  /// The closest directory at or above [from] that has a project.yaml.
  static String findRoot(String from) {
    var directory = p.absolute(from);
    while (true) {
      if (File(p.join(directory, projectConfigPath)).existsSync()) return directory;
      final parent = p.dirname(directory);
      if (parent == directory) {
        throw CliException('No $projectConfigPath found in $from or above it.');
      }
      directory = parent;
    }
  }

  static Project load(String from) {
    final root = findRoot(from);
    final config = _readYaml(p.join(root, projectConfigPath));
    _checkKeys(config, 'project.yaml', {
      'app_directory',
      'emulator',
      'goldens',
      'urls',
      'browser_profile',
      'run',
      'tests',
      'commands',
    });

    final appDirectory = _string(config, 'app_directory') ?? '.';

    EmulatorConfig? emulator;
    final emulatorMap = _map(config, 'emulator');
    if (emulatorMap != null) {
      _checkKeys(emulatorMap, 'emulator', {
        'project',
        'region',
        'java_version',
        'env',
        'functions',
        'env_files',
        'firebase_tools',
      });
      final projectId = _string(emulatorMap, 'project');
      if (projectId == null) throw CliException('project.yaml: emulator.project is missing.');
      emulator = EmulatorConfig(
        projectId: projectId,
        region: _string(emulatorMap, 'region') ?? 'us-central1',
        javaVersion: _string(emulatorMap, 'java_version'),
        environment: _stringMap(emulatorMap, 'env'),
        functions: _stringMap(emulatorMap, 'functions'),
        envFiles: {
          for (final entry in (_map(emulatorMap, 'env_files') ?? const <String, Object?>{}).entries)
            entry.key: entry.value is List
                ? [for (final name in entry.value! as List<Object?>) '$name']
                : throw CliException('project.yaml: env_files.${entry.key} must be a list of variable names.'),
        },
        firebaseTools: _string(emulatorMap, 'firebase_tools'),
      );
    }

    final goldens = _map(config, 'goldens') ?? const {};
    _checkKeys(goldens, 'goldens', {'directory', 'tags'});

    final run = _map(config, 'run') ?? const {};
    _checkKeys(run, 'run', {'target', 'devices'});

    final deployFile = File(p.join(root, '.anyhoo', 'deploy.yaml'));
    final deploy = deployFile.existsSync() ? _readYaml(deployFile.path) : const <String, Object?>{};
    final firebaseProjects = <String, String>{};
    for (final flavor in (_map(deploy, 'flavors') ?? const {}).entries) {
      final id = flavor.value is Map ? (flavor.value as Map)['firebase_project_id'] : null;
      if (id != null) firebaseProjects[flavor.key] = '$id';
    }

    return Project(
      root: root,
      appDirectory: appDirectory,
      emulator: emulator,
      goldensDirectory: _string(goldens, 'directory'),
      goldensTags: _string(goldens, 'tags') ?? 'golden',
      urls: _stringMap(config, 'urls'),
      browserProfile: _string(config, 'browser_profile'),
      firebaseProjects: firebaseProjects,
      defaultFlavor: _string(deploy, 'default_flavor'),
      ports: _readPorts(root),
      runTarget: _string(run, 'target') ?? 'lib/app/main/main.dart',
      devices: _stringMap(run, 'devices'),
      tests: _stringMap(config, 'tests'),
      commands: _stringMap(config, 'commands'),
    );
  }

  final String root;
  final String appDirectory;
  final EmulatorConfig? emulator;
  final String? goldensDirectory;
  final String goldensTags;
  final Map<String, String> urls;
  final String? browserProfile;

  /// Flavor to Firebase project id, from deploy.yaml.
  final Map<String, String> firebaseProjects;
  final String? defaultFlavor;

  /// Emulator name to port.
  final Map<String, int> ports;

  final String runTarget;

  /// Name to device id, for `run -d`.
  final Map<String, String> devices;

  /// Suite name to shell command, replacing what would be worked out.
  final Map<String, String> tests;

  /// The project's own commands, for `script`.
  final Map<String, String> commands;

  String get appPath => p.normalize(p.join(root, appDirectory));

  EmulatorConfig get requireEmulator => emulator ?? (throw CliException('project.yaml has no `emulator:` section.'));

  static Map<String, int> _readPorts(String root) {
    final file = File(p.join(root, 'firebase.json'));
    if (!file.existsSync()) return {};
    final Object? json;
    try {
      json = jsonDecode(file.readAsStringSync());
    } on FormatException catch (e) {
      throw CliException('firebase.json is not valid JSON: ${e.message}');
    }
    final emulators = json is Map ? json['emulators'] : null;
    if (emulators is! Map) return {};
    final ports = <String, int>{};
    for (final entry in emulators.entries) {
      final value = entry.value;
      if (value is! Map) continue;
      final port = value['port'];
      final name = '${entry.key}';
      if (port is int) {
        ports[name] = port;
      } else if (_defaultPorts[name] case final fallback?) {
        ports[name] = fallback;
      }
    }
    return ports;
  }

  int port(String name) => ports[name] ?? _defaultPorts[name] ?? (throw CliException('Unknown emulator "$name".'));
}

Map<String, Object?> _readYaml(String path) {
  final Object? yaml;
  try {
    yaml = loadYaml(File(path).readAsStringSync());
  } on YamlException catch (e) {
    throw CliException('$path: ${e.message}');
  }
  if (yaml == null) return {};
  if (yaml is! Map) throw CliException('$path: expected a map.');
  return {for (final entry in yaml.entries) '${entry.key}': entry.value as Object?};
}

void _checkKeys(Map<String, Object?> map, String where, Set<String> known) {
  final unknown = map.keys.where((key) => !known.contains(key));
  if (unknown.isNotEmpty) {
    throw CliException('$where: unknown key "${unknown.first}". Known keys: ${known.join(', ')}.');
  }
}

String? _string(Map<String, Object?> map, String key) => map[key]?.toString();

Map<String, Object?>? _map(Map<String, Object?> map, String key) {
  final value = map[key];
  if (value == null) return null;
  if (value is! Map) throw CliException('project.yaml: "$key" must be a map.');
  return {for (final entry in value.entries) '${entry.key}': entry.value as Object?};
}

Map<String, String> _stringMap(Map<String, Object?> map, String key) => {
  for (final entry in (_map(map, key) ?? const <String, Object?>{}).entries) entry.key: '${entry.value}',
};
