import 'dart:io';

import 'package:path/path.dart' as p;

const defaultSecretsConfig = 'scripts/secrets-config.txt';
const _replaceConfig = 'scripts/secrets-replace-config.txt';
const _encryptedDirectory = 'secrets';
const _temporarySuffix = '.anyhoo-tmp';

/// Runs `sops` with [args] in [workingDirectory].
typedef SopsRunner = Future<ProcessResult> Function(List<String> args,
    {required String workingDirectory, Map<String, String>? environment});

/// One line of the secrets config: `|filename|directory|tags|`.
class SecretEntry {
  const SecretEntry(this.name, this.directory, [this.tags = const []]);

  final String name;
  final String directory;
  final List<String> tags;

  /// The plain file, relative to the project root.
  String get path => p.posix.normalize(p.posix.join(directory, name));

  /// The encrypted file, relative to the project root.
  String get encryptedPath => p.posix.join(_encryptedDirectory, '$path.enc');

  /// Untagged entries are always wanted; no [selected] tags means everything.
  bool wanted(Set<String> selected) => selected.isEmpty || tags.isEmpty || tags.any(selected.contains);
}

List<SecretEntry> parseSecretsConfig(String text) {
  final entries = <SecretEntry>[];
  for (final line in text.split('\n')) {
    final trimmed = line.trim();
    if (trimmed.isEmpty || trimmed.startsWith('#')) continue;
    final fields = trimmed.split('|').map((field) => field.trim()).toList();
    if (fields.first.isEmpty) fields.removeAt(0);
    if (fields.isNotEmpty && fields.last.isEmpty) fields.removeLast();
    if (fields.length < 2 || fields.length > 3 || fields[0].isEmpty || fields[1].isEmpty) {
      throw FormatException('Expected |filename|directory| or |filename|directory|tags|, got: $trimmed');
    }
    final tags = fields.length == 3 ? fields[2].split(',').map((tag) => tag.trim()).where((t) => t.isNotEmpty) : null;
    entries.add(SecretEntry(fields[0], fields[1], [...?tags]));
  }
  return entries;
}

/// The store of a file's encrypted form. It has to be named when decrypting:
/// `.enc` says nothing, and sops then assumes JSON.
({String input, String output}) _formats(String name) => switch (p.extension(name).toLowerCase()) {
      '.json' => (input: 'json', output: 'json'),
      '.yaml' || '.yml' => (input: 'yaml', output: 'yaml'),
      '.env' => (input: 'dotenv', output: 'dotenv'),
      // Everything else (keystores, plists, …) is encrypted as binary in a JSON envelope.
      _ => name == '.env' ? (input: 'dotenv', output: 'dotenv') : (input: 'json', output: 'binary'),
    };

class Secrets {
  Secrets({required this.root, required this.sops, required this.log, this.configFile = defaultSecretsConfig});

  final String root;
  final SopsRunner sops;
  final void Function(String line) log;
  final String configFile;

  List<SecretEntry> entries() {
    final file = File(p.join(root, configFile));
    if (!file.existsSync()) throw FileSystemException('No secrets config', file.path);
    return parseSecretsConfig(file.readAsStringSync());
  }

  /// Decrypts every wanted file. A file that has no encrypted form is skipped;
  /// one that fails is left as it was, and the result is false.
  Future<bool> decrypt({Set<String> tags = const {}, Map<String, String>? environment}) async {
    var ok = true;
    for (final entry in entries().where((entry) => entry.wanted(tags))) {
      if (!File(p.join(root, entry.encryptedPath)).existsSync()) {
        log('skipped    ${entry.path} (no ${entry.encryptedPath})');
        continue;
      }
      final formats = _formats(entry.name);
      final error = await _write(
          entry.path,
          [
            '-d',
            '--input-type=${formats.input}',
            '--output-type=${formats.output}',
          ],
          entry.encryptedPath,
          environment);
      if (error == null) {
        log('decrypted  ${entry.path}');
      } else {
        ok = false;
        log('FAILED     ${entry.path}: $error');
      }
    }
    if (ok) _replacePlaceholders();
    return ok;
  }

  /// Encrypts every wanted file that changed since it was last encrypted.
  Future<bool> encrypt({Set<String> tags = const {}, Map<String, String>? environment}) async {
    final rules = File(p.join(root, '.sops.yaml'));
    if (!rules.existsSync()) throw FileSystemException('No .sops.yaml. Run `anyhoo secrets init`', rules.path);
    var ok = true;
    for (final entry in entries().where((entry) => entry.wanted(tags))) {
      final source = File(p.join(root, entry.path));
      final target = File(p.join(root, entry.encryptedPath));
      if (!source.existsSync()) {
        log('skipped    ${entry.path} (not there)');
        continue;
      }
      // An empty file is what a failed run of the old script left behind.
      if (target.existsSync() &&
          target.lengthSync() > 0 &&
          target.lastModifiedSync().isAfter(source.lastModifiedSync()) &&
          target.lastModifiedSync().isAfter(rules.lastModifiedSync())) {
        log('unchanged  ${entry.path}');
        continue;
      }
      final error = await _write(entry.encryptedPath, ['-e'], entry.path, environment);
      if (error == null) {
        log('encrypted  ${entry.path}');
      } else {
        ok = false;
        log('FAILED     ${entry.path}: $error');
      }
    }
    return ok;
  }

  /// Has sops write [target] from [source] through a temporary file, so that a
  /// failure never leaves [target] empty or half written. Returns the error.
  Future<String?> _write(String target, List<String> args, String source, Map<String, String>? environment) async {
    final file = File(p.join(root, target));
    file.parent.createSync(recursive: true);
    final temporary = File('${file.path}$_temporarySuffix');
    try {
      final result = await sops(
        [...args, '--output', temporary.path, source],
        workingDirectory: root,
        environment: environment,
      );
      if (result.exitCode == 127) return 'sops is not installed';
      if (result.exitCode != 0) return '${result.stderr}'.trim();
      if (!temporary.existsSync()) return 'sops wrote nothing';
      temporary.renameSync(file.path);
      return null;
    } finally {
      if (temporary.existsSync()) temporary.deleteSync();
    }
  }

  /// Puts values from `.env` where `secrets-replace-config.txt` names them.
  void _replacePlaceholders() {
    final config = File(p.join(root, _replaceConfig));
    final env = File(p.join(root, '.env'));
    if (!config.existsSync() || !env.existsSync()) return;
    final values = <String, String>{};
    for (final line in env.readAsLinesSync()) {
      final equals = line.indexOf('=');
      if (equals > 0) {
        values[line.substring(0, equals)] = line.substring(equals + 1).replaceAll(RegExp(r'^"|"$'), '');
      }
    }
    for (final line in config.readAsLinesSync()) {
      final fields = line.split('|').map((f) => f.trim()).where((f) => f.isNotEmpty).toList();
      if (line.trim().startsWith('#') || fields.length != 2) continue;
      final value = values[fields[0]];
      final file = File(p.join(root, fields[1]));
      if (value == null || value.isEmpty || !file.existsSync()) continue;
      file.writeAsStringSync(file.readAsStringSync().replaceAll(fields[0], value));
      log('replaced   ${fields[0]} in ${fields[1]}');
    }
  }
}
