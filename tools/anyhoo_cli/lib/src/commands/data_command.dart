import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:path/path.dart' as p;

import '../context.dart';
import '../data/emulator_data.dart';
import '../project.dart';

const _jsonDirectory = 'emulatorData/json';

class DataCommand extends Command<int> {
  DataCommand(Context context) {
    addSubcommand(_Export(context));
    addSubcommand(_Import(context));
    addSubcommand(_Save(context));
  }

  @override
  String get name => 'data';

  @override
  String get description => 'Move data in and out of the running emulators.';
}

EmulatorData _data(Context context, Project project) => EmulatorData(
  projectId: project.requireEmulator.projectId,
  authPort: project.port('auth'),
  firestorePort: project.port('firestore'),
  log: context.out.writeln,
);

/// A path typed on the command line, or [fallback] inside the project.
String _path(Context context, Project project, String? typed, String fallback) =>
    p.normalize(typed == null ? p.join(project.root, fallback) : p.join(context.directory, typed));

class _Export extends Command<int> {
  _Export(this._context) {
    argParser.addOption('out', help: 'Directory to write to. Default: $_jsonDirectory.');
  }

  final Context _context;

  @override
  String get name => 'export';

  @override
  String get description => 'Write the Auth users and Firestore documents as JSON.';

  @override
  Future<int> run() async {
    final project = Project.load(_context.directory);
    final data = _data(_context, project);
    try {
      await data.exportTo(Directory(_path(_context, project, argResults!.option('out'), _jsonDirectory)));
    } finally {
      data.close();
    }
    return 0;
  }
}

class _Import extends Command<int> {
  _Import(this._context) {
    argParser
      ..addOption('from', help: 'Directory to read from. Default: $_jsonDirectory.')
      ..addOption('file', help: 'One file, instead of the default name in --from.');
  }

  final Context _context;

  @override
  String get name => 'import';

  @override
  String get description => 'Load JSON into the emulators: users, firestore, or both.';

  @override
  String get invocation => 'anyhoo data import [users|firestore]';

  @override
  Future<int> run() async {
    final args = argResults!;
    final what = args.rest.firstOrNull;
    if (args.rest.length > 1 || (what != null && what != 'users' && what != 'firestore')) {
      usageException('Expected `users`, `firestore` or nothing.');
    }
    final file = args.option('file');
    if (file != null && what == null) usageException('--file needs `users` or `firestore`.');

    final project = Project.load(_context.directory);
    final directory = _path(_context, project, args.option('from'), _jsonDirectory);
    File source(String name) => File(file == null ? p.join(directory, name) : p.join(_context.directory, file));

    final data = _data(_context, project);
    try {
      if (what != 'firestore') await data.importUsers(source(authFileName));
      if (what != 'users') await data.importDocuments(source(firestoreFileName));
    } finally {
      data.close();
    }
    return 0;
  }
}

class _Save extends Command<int> {
  _Save(this._context);

  final Context _context;

  @override
  String get name => 'save';

  @override
  String get description =>
      "Save everything with the emulators' own export (default: emulatorData), to use with `emulator start --import`.";

  @override
  String get invocation => 'anyhoo data save [directory]';

  @override
  Future<int> run() async {
    final project = Project.load(_context.directory);
    final directory = _path(_context, project, argResults!.rest.firstOrNull, 'emulatorData');
    return _context.processes.run('firebase', [
      'emulators:export',
      directory,
      '--force',
      '--project',
      project.requireEmulator.projectId,
    ], workingDirectory: project.root);
  }
}
