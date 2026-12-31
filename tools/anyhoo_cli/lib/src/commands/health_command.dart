import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:path/path.dart' as p;

import '../context.dart';
import '../kanban/workspace.dart';
import '../project.dart';
import '../user_config.dart';

/// Anyhoo Central owns the health rules; this runs its script.
const _script = 'tool/health.dart';

class HealthCommand extends Command<int> {
  HealthCommand(this._context) {
    argParser
      ..addFlag('all', help: 'Every project in your config.', negatable: false)
      ..addFlag('json', help: 'Machine-readable output.', negatable: false)
      ..addOption('min', help: 'Exit 1 when a score is below this.');
  }

  final Context _context;

  @override
  String get name => 'health';

  @override
  String get description => 'Score a project the way Anyhoo Central does.';

  @override
  String get invocation => 'anyhoo health [directory...]';

  @override
  Future<int> run() async {
    final min = argResults!.option('min');
    if (min != null && int.tryParse(min) == null) usageException('--min takes a whole number.');
    final named = argResults!.rest.map((path) => p.normalize(p.join(_context.directory, path))).toList();
    final all = argResults!.flag('all');
    if (all && named.isNotEmpty) usageException('Give directories or --all, not both.');

    final targets = all ? workspaceProjects(_context) : named;
    if (targets.isEmpty) targets.add(await _current());

    return _context.processes.run('dart', [
      'run',
      _script,
      if (argResults!.flag('json')) '--json',
      if (min != null) '--min=$min',
      ...targets,
    ], workingDirectory: await _central());
  }

  /// The project here, or else the repository here: it need not be set up for anyhoo.
  Future<String> _current() async {
    try {
      return Project.findRoot(_context.directory);
    } on CliException {
      final result = await _context.processes.capture('git', [
        'rev-parse',
        '--show-toplevel',
      ], workingDirectory: _context.directory);
      return result.exitCode == 0 ? '${result.stdout}'.trim() : _context.directory;
    }
  }

  /// The app directory of an Anyhoo Central checkout: the one around here, or
  /// one listed in the user's config.
  Future<String> _central() async {
    final candidates = [await _current(), ...UserConfig.load(_context).projects.keys];
    for (final root in candidates) {
      final app = p.join(root, 'apps', 'app');
      if (File(p.join(app, _script)).existsSync()) return app;
    }
    throw CliException(
      'The health check needs an anyhoocentral checkout. Add it under `projects:` in '
      '${UserConfig.pathFor(_context)}, and update it if it is already there.',
    );
  }
}
