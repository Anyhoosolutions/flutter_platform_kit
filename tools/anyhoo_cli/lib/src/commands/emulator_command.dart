import 'dart:convert';
import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:path/path.dart' as p;

import '../context.dart';
import '../project.dart';

class EmulatorCommand extends Command<int> {
  EmulatorCommand(Context context) {
    addSubcommand(_Start(context));
    addSubcommand(_Stop(context));
    addSubcommand(_Status(context));
  }

  @override
  String get name => 'emulator';

  @override
  String get description => 'Start, stop and check the Firebase emulators.';
}

/// The environment the emulators run with: the configured variables, a local
/// URL per configured function and, when asked for, the right Java.
Future<Map<String, String>> emulatorEnvironment(Context context, Project project) async {
  final emulator = project.requireEmulator;
  final environment = {
    ...emulator.environment,
    for (final entry in emulator.functions.entries)
      entry.key:
          'http://127.0.0.1:${project.port('functions')}/${emulator.projectId}/${emulator.region}/${entry.value}',
  };

  final version = emulator.javaVersion;
  // Only macOS has a standard way to look a JDK up by version.
  if (version != null && context.operatingSystem == 'macos') {
    final result = await context.processes.capture('/usr/libexec/java_home', ['-v', version]);
    if (result.exitCode != 0) {
      throw CliException('Java $version was not found. Install it, or change emulator.java_version.');
    }
    final home = '${result.stdout}'.trim();
    environment['JAVA_HOME'] = home;
    environment['PATH'] = '$home/bin:${context.environment['PATH'] ?? ''}';
  }
  return environment;
}

class _Start extends Command<int> {
  _Start(this._context) {
    argParser
      ..addOption('import', help: 'Start with the data in this directory.')
      ..addFlag('export-on-exit', help: 'Save the data back to the --import directory when stopping.')
      ..addFlag('dry-run', help: 'Print what would run, without running it.', negatable: false);
  }

  final Context _context;

  @override
  String get name => 'start';

  @override
  String get description => 'Start the emulators and stay attached. Arguments after -- go to firebase.';

  @override
  Future<int> run() async {
    final args = argResults!;
    final project = Project.load(_context.directory);
    final data = args.option('import');
    if (args.flag('export-on-exit') && data == null) {
      usageException('--export-on-exit needs --import.');
    }
    final command = [
      'emulators:start',
      '--project',
      project.requireEmulator.projectId,
      // Relative to where the command was typed, not to the project root.
      if (data != null) ...['--import', p.normalize(p.join(_context.directory, data))],
      if (args.flag('export-on-exit')) '--export-on-exit',
      ...args.rest,
    ];
    final environment = await emulatorEnvironment(_context, project);

    if (args.flag('dry-run')) {
      for (final entry in environment.entries.where((e) => e.key != 'PATH')) {
        _context.out.writeln('${entry.key}=${entry.value}');
      }
      _context.out.writeln('firebase ${command.join(' ')}');
      return 0;
    }
    return _context.processes.run('firebase', command, workingDirectory: project.root, environment: environment);
  }
}

class _Stop extends Command<int> {
  _Stop(this._context);

  final Context _context;

  @override
  String get name => 'stop';

  @override
  String get description => "Stop this project's emulators.";

  @override
  Future<int> run() async {
    final project = Project.load(_context.directory);
    final projectId = project.requireEmulator.projectId;
    // The emulator hub writes its process id here while it runs.
    final locator = File(p.join(_context.tempDirectory, 'hub-$projectId.json'));
    int? pid;
    if (locator.existsSync()) {
      try {
        final json = jsonDecode(locator.readAsStringSync());
        if (json is Map && json['pid'] is int) pid = json['pid'] as int;
      } on FormatException {
        // A half-written file: treated as not running.
      }
    }
    if (pid == null || !_context.processes.interrupt(pid)) {
      _context.out.writeln('No emulators are running for $projectId.');
      return 0;
    }
    _context.out.writeln('Asked the emulators for $projectId (process $pid) to stop.');
    return 0;
  }
}

class _Status extends Command<int> {
  _Status(this._context);

  final Context _context;

  @override
  String get name => 'status';

  @override
  String get description => 'Show which emulator ports are in use. Exits 1 when none is.';

  @override
  Future<int> run() async {
    final project = Project.load(_context.directory);
    var up = 0;
    for (final entry in project.ports.entries) {
      final listening = await _context.processes.isListening(entry.value);
      if (listening) up++;
      _context.out.writeln('${entry.key.padRight(10)} ${entry.value}  ${listening ? 'running' : '-'}');
    }
    return up > 0 ? 0 : 1;
  }
}
