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
    addSubcommand(_Host(context));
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

/// Runs `firebase <args>` in the project, with the version it pins.
Future<int> runFirebase(Context context, Project project, List<String> args, {Map<String, String>? environment}) {
  final version = project.requireEmulator.firebaseTools;
  return context.processes.run(
    version == null ? 'firebase' : 'npx',
    [
      if (version != null) ...['-y', 'firebase-tools@$version'],
      ...args,
    ],
    workingDirectory: project.root,
    environment: environment,
  );
}

/// Writes the project's `env_files` from [environment].
void writeEnvFiles(Project project, Map<String, String> environment) {
  for (final entry in project.requireEmulator.envFiles.entries) {
    final lines = [
      for (final name in entry.value)
        if (environment[name] case final value?)
          '$name=$value'
        else
          throw CliException('env_files.${entry.key}: "$name" is not in emulator.env or emulator.functions.'),
    ];
    final file = File(p.join(project.root, entry.key));
    file.parent.createSync(recursive: true);
    file.writeAsStringSync('${lines.join('\n')}\n');
    // Firebase lets .env.local win over the project's env file, so a leftover
    // one would silently override what was just written.
    final local = File(p.join(file.parent.path, '.env.local'));
    if (p.basename(file.path) != '.env.local' && local.existsSync()) local.deleteSync();
  }
}

/// Writes this machine's network address to the app's
/// `config/emulator.local.json`, so a phone can reach the emulators.
Future<void> writeEmulatorHost(Context context, Project project) async {
  final address = await context.processes.lanAddress();
  if (address == null) throw CliException('No network address found. Join the same network as the phone.');
  File(p.join(project.appPath, 'config', 'emulator.local.json'))
    ..createSync(recursive: true)
    ..writeAsStringSync('${jsonEncode({'EMULATOR_HOST': address})}\n');
  context.out.writeln('EMULATOR_HOST=$address');
}

class _Host extends Command<int> {
  _Host(this._context);

  final Context _context;

  @override
  String get name => 'host';

  @override
  String get description => 'Write config/emulator.local.json, so a phone can reach the emulators.';

  @override
  Future<int> run() async {
    await writeEmulatorHost(_context, Project.load(_context.directory));
    return 0;
  }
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
    writeEnvFiles(project, environment);
    return runFirebase(_context, project, command, environment: environment);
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
