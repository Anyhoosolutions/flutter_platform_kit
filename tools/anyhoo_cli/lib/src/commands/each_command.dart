import 'package:args/args.dart';
import 'package:args/command_runner.dart';

import '../cli.dart';
import '../context.dart';
import '../kanban/board.dart';
import '../kanban/workspace.dart';

/// Commands that make no sense, or are too risky, across every project.
const _refused = {'each', 'new', 'deploy'};

class EachCommand extends Command<int> {
  EachCommand(this._context);

  final Context _context;

  @override
  final ArgParser argParser = ArgParser.allowAnything();

  @override
  String get name => 'each';

  @override
  String get description => 'Run an anyhoo command (or with --shell, any command) in every workspace project.';

  @override
  String get invocation => 'anyhoo each [--shell] <command...>';

  @override
  Future<int> run() async {
    var command = argResults!.rest;
    final shell = command.firstOrNull == '--shell';
    if (shell) command = command.sublist(1);
    if (command.isEmpty) usageException('Give the command to run.');
    if (!shell && _refused.contains(command.first)) {
      throw CliException('`${command.first}` cannot run across projects.');
    }

    final failed = <String>[];
    for (final root in workspaceProjects(_context)) {
      final project = Board.nameOf(root);
      _context.out.writeln('\n== $project');
      var code = 1;
      try {
        code = shell
            ? await _context.processes.run(command.first, command.sublist(1), workingDirectory: root)
            : await runAnyhoo(command, _context.at(root));
      } on CliException catch (e) {
        _context.err.writeln(e.message);
      }
      if (code != 0) failed.add(project);
    }
    if (failed.isNotEmpty) _context.err.writeln('\nFailed in: ${failed.join(', ')}');
    return failed.isEmpty ? 0 : 1;
  }
}
