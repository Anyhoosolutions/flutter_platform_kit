import 'dart:io';

import 'package:anyhoo_deploy/secrets.dart';
import 'package:args/command_runner.dart';
import 'package:path/path.dart' as p;

import '../context.dart';
import '../project.dart';

class SecretsCommand extends Command<int> {
  SecretsCommand(Context context) {
    addSubcommand(_Init(context));
    addSubcommand(_Secrets(context, 'encrypt', 'Encrypt the files that changed.'));
    addSubcommand(_Secrets(context, 'decrypt', 'Decrypt them again.'));
  }

  @override
  String get name => 'secrets';

  @override
  String get description => 'SOPS-encrypted project files, listed in $defaultSecretsConfig.';
}

/// The directory secrets work in: the project root, or for a project not set up
/// for anyhoo yet, the current directory.
String _root(Context context) {
  try {
    return Project.findRoot(context.directory);
  } on CliException {
    return context.directory;
  }
}

/// Where the age key comes from, the same places `anyhoo_deploy` looks.
Map<String, String> _ageKey(Context context, String root) {
  final local = File(p.join(root, 'age-key.txt'));
  if (local.existsSync()) return {'SOPS_AGE_KEY_FILE': local.path};
  final env = context.environment;
  if ((env['SOPS_AGE_KEY'] ?? env['SOPS_AGE_KEY_FILE'] ?? '').isNotEmpty) return {};
  final home = env['HOME'] ?? env['USERPROFILE'] ?? '';
  final shared = File(p.join(home, '.config', 'anyhoo', '${p.basename(root)}-age-key.txt'));
  if (shared.existsSync()) return {'SOPS_AGE_KEY_FILE': shared.path};
  throw CliException(
    'No age key. Put it in ${local.path} or ${shared.path}, or set SOPS_AGE_KEY or SOPS_AGE_KEY_FILE.',
  );
}

class _Secrets extends Command<int> {
  _Secrets(this._context, this.name, this.description) {
    argParser
      ..addOption('config', help: 'The list of files.', defaultsTo: defaultSecretsConfig)
      ..addMultiOption('tags', help: 'Only untagged entries and these tags.');
  }

  final Context _context;

  @override
  final String name;

  @override
  final String description;

  @override
  Future<int> run() async {
    final root = _root(_context);
    final secrets = Secrets(
      root: root,
      configFile: argResults!.option('config')!,
      log: _context.out.writeln,
      sops: (args, {required workingDirectory, environment}) =>
          _context.processes.capture('sops', args, workingDirectory: workingDirectory, environment: environment),
    );
    final tags = argResults!.multiOption('tags').toSet();
    try {
      final ok = name == 'encrypt'
          ? await secrets.encrypt(tags: tags)
          : await secrets.decrypt(tags: tags, environment: _ageKey(_context, root));
      return ok ? 0 : 1;
    } on FileSystemException catch (e) {
      throw CliException('${e.message}: ${e.path}');
    } on FormatException catch (e) {
      throw CliException(e.message);
    }
  }
}

class _Init extends Command<int> {
  _Init(this._context);

  final Context _context;

  @override
  String get name => 'init';

  @override
  String get description => 'Create this project\'s age key, .sops.yaml and secrets config.';

  @override
  Future<int> run() async {
    final root = _root(_context);
    final key = File(p.join(root, 'age-key.txt'));
    final rules = File(p.join(root, '.sops.yaml'));
    // A new key would not open what the old one encrypted.
    // The app starter ships a .sops.yaml that only holds a placeholder.
    final placeholder = rules.existsSync() && rules.readAsStringSync().contains('PUBLIC_AGE_KEY');
    for (final file in [key, if (!placeholder) rules]) {
      if (file.existsSync()) throw CliException('${file.path} already exists. Nothing was changed.');
    }

    // Ignored before it exists, so it cannot be committed by accident.
    final ignore = File(p.join(root, '.gitignore'));
    final ignored = ignore.existsSync() ? ignore.readAsStringSync() : '';
    if (!ignored.split('\n').contains('age-key.txt')) {
      ignore.writeAsStringSync('$ignored${ignored.isEmpty || ignored.endsWith('\n') ? '' : '\n'}age-key.txt\n');
    }

    final created = await _context.processes.capture('age-keygen', ['-o', key.path]);
    final public = await _context.processes.capture('age-keygen', ['-y', key.path]);
    if (created.exitCode != 0 || public.exitCode != 0) {
      throw CliException('age-keygen failed. Is age installed? ${created.stderr}'.trim());
    }
    rules.writeAsStringSync("creation_rules:\n  - age: '${'${public.stdout}'.trim()}'\n");

    final config = File(p.join(root, defaultSecretsConfig));
    if (!config.existsSync()) {
      config
        ..createSync(recursive: true)
        ..writeAsStringSync('# |filename|directory|\n# |.env|.|\n');
    }
    _context.out.writeln('Created ${key.path} (keep a copy somewhere safe) and ${rules.path}.');
    return 0;
  }
}
