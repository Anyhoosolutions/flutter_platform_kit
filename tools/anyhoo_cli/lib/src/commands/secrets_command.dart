import 'dart:io';
import 'dart:isolate';

import 'package:args/args.dart';
import 'package:args/command_runner.dart';
import 'package:path/path.dart' as p;

import '../context.dart';
import '../project.dart';

/// The kit's SOPS script [name], next to the installed package.
String? sopsScript(String name) {
  final uri = Isolate.resolvePackageUriSync(Uri.parse('package:anyhoo_deploy/anyhoo_deploy.dart'));
  if (uri == null) return null;
  final script = p.normalize(p.join(p.dirname(p.dirname(uri.toFilePath())), '..', 'sops_secrets', name));
  return File(script).existsSync() ? script : null;
}

class SecretsCommand extends Command<int> {
  SecretsCommand(Context context) {
    addSubcommand(_Secrets(context, 'encrypt', 'Encrypt the files in scripts/secrets-config.txt.'));
    addSubcommand(_Secrets(context, 'decrypt', 'Decrypt them again.'));
  }

  @override
  String get name => 'secrets';

  @override
  String get description => 'SOPS-encrypted project files.';
}

class _Secrets extends Command<int> {
  _Secrets(this._context, this.name, this.description);

  final Context _context;

  @override
  final ArgParser argParser = ArgParser.allowAnything();

  @override
  final String name;

  @override
  final String description;

  @override
  Future<int> run() async {
    final project = Project.load(_context.directory);
    final script = sopsScript('$name-secrets.sh');
    if (script == null) throw CliException('Could not find $name-secrets.sh next to anyhoo. Reinstall it.');
    return _context.processes.run('bash', [script, ...argResults!.rest], workingDirectory: project.root);
  }
}
