import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:path/path.dart' as p;

import '../context.dart';
import '../project.dart';

class GoldensCommand extends Command<int> {
  GoldensCommand(Context context) {
    addSubcommand(_Goldens(context, 'update', 'Regenerate the golden images.', update: true));
    addSubcommand(_Goldens(context, 'check', 'Compare against the golden images.', update: false));
  }

  @override
  String get name => 'goldens';

  @override
  String get description => 'Golden (screenshot) tests.';
}

class _Goldens extends Command<int> {
  _Goldens(this._context, this.name, this.description, {required this.update});

  final Context _context;
  final bool update;

  @override
  final String name;

  @override
  final String description;

  @override
  Future<int> run() async {
    final project = Project.load(_context.directory);
    var directory = project.goldensDirectory;
    // Scope to the golden tests where possible: --tags filters only after every
    // test file is compiled, so an unrelated compile error would fail the run.
    directory ??= Directory(p.join(project.appPath, 'test', 'goldens')).existsSync() ? 'test/goldens' : null;
    return _context.processes.run('flutter', [
      'test',
      ?directory,
      if (update) '--update-goldens',
      '--tags=${project.goldensTags}',
      ...argResults!.rest,
    ], workingDirectory: project.appPath);
  }
}
