import 'package:args/args.dart';
import 'package:args/command_runner.dart';

import '../context.dart';
import '../project.dart';

/// Project-specific commands, listed under `commands:` in project.yaml.
class ScriptCommand extends Command<int> {
  ScriptCommand(this._context);

  final Context _context;

  @override
  final ArgParser argParser = ArgParser.allowAnything();

  @override
  String get name => 'script';

  @override
  String get description => "Run one of the project's own commands; without a name, list them.";

  @override
  String get invocation => 'anyhoo script [name] [arguments]';

  @override
  Future<int> run() async {
    final project = Project.load(_context.directory);
    final rest = argResults!.rest;
    if (rest.isEmpty) {
      for (final entry in project.commands.entries) {
        _context.out.writeln('${entry.key}: ${entry.value}');
      }
      return 0;
    }
    final command = project.commands[rest.first];
    if (command == null) {
      throw CliException('No command "${rest.first}". This project has: ${project.commands.keys.join(', ')}.');
    }
    return _context.processes.run('bash', [
      '-c',
      '$command "\$@"',
      rest.first,
      ...rest.skip(1),
    ], workingDirectory: project.root);
  }
}
