import 'dart:convert';
import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:path/path.dart' as p;

import '../context.dart';
import '../project.dart';
import 'emulator_command.dart';

/// One command of a test suite.
typedef TestStep = ({String label, String executable, List<String> args, String directory});

/// The suites of [project] by name, worked out from its folders and then
/// overridden by `tests:` in project.yaml.
Map<String, List<TestStep>> testSuites(Project project) {
  final suites = <String, List<TestStep>>{};
  bool has(String path) => FileSystemEntity.typeSync(p.join(project.root, path)) != FileSystemEntityType.notFound;

  void add(String suite, String directory, String executable, List<String> args) {
    suites.putIfAbsent(suite, () => []).add((
      label: directory == '.' ? suite : '$suite ($directory)',
      executable: executable,
      args: args,
      directory: p.normalize(p.join(project.root, directory)),
    ));
  }

  /// `flutter test` or `dart test`, going by the package's pubspec.
  void addPackage(String suite, String directory, {List<String> args = const []}) {
    if (!has('$directory/test') || !has('$directory/pubspec.yaml')) return;
    final pubspec = File(p.join(project.root, directory, 'pubspec.yaml')).readAsStringSync();
    add(suite, directory, pubspec.contains('sdk: flutter') ? 'flutter' : 'dart', ['test', ...args]);
  }

  // Goldens have their own command.
  addPackage('unit', project.appDirectory, args: ['--exclude-tags=${project.goldensTags}']);
  final packages = Directory(p.join(project.root, 'packages'));
  if (packages.existsSync()) {
    final names = packages.listSync().whereType<Directory>().map((d) => p.basename(d.path)).toList()..sort();
    for (final name in names) {
      addPackage('unit', 'packages/$name');
    }
  }

  Map<String, Object?> scripts(String directory) {
    final file = File(p.join(project.root, directory, 'package.json'));
    if (!file.existsSync()) return const {};
    try {
      final json = jsonDecode(file.readAsStringSync());
      final value = json is Map ? json['scripts'] : null;
      return value is Map ? value.cast<String, Object?>() : const {};
    } on FormatException catch (e) {
      throw CliException('$directory/package.json is not valid JSON: ${e.message}');
    }
  }

  addPackage('functions', 'functions');
  if (scripts('functions').containsKey('test')) add('functions', 'functions', 'npm', ['test']);
  if (scripts('rules-tests').containsKey('test')) add('rules', 'rules-tests', 'npm', ['test']);
  if (scripts('functions-triggers').containsKey('test:emulator')) {
    add('triggers', 'functions-triggers', 'npm', ['run', 'test:emulator']);
  }
  if (has('${project.appDirectory}/patrol_test')) {
    add('e2e', project.appDirectory, 'patrol', ['test', '-d', 'chrome']);
  }

  for (final entry in project.tests.entries) {
    suites[entry.key] = [
      (label: entry.key, executable: 'bash', args: ['-c', entry.value], directory: project.root),
    ];
  }
  return suites;
}

class TestCommand extends Command<int> {
  TestCommand(this._context) {
    argParser.addFlag('list', abbr: 'l', help: 'Show the suites and their commands.', negatable: false);
  }

  final Context _context;

  @override
  String get name => 'test';

  @override
  String get description => 'Run test suites: all but e2e by default, `all` for every one.';

  @override
  String get invocation => 'anyhoo test [suite...]';

  @override
  Future<int> run() async {
    final project = Project.load(_context.directory);
    final suites = testSuites(project);
    final wanted = argResults!.rest;

    if (argResults!.flag('list')) {
      for (final steps in suites.values) {
        for (final step in steps) {
          _context.out.writeln('${step.label}: ${step.executable} ${step.args.join(' ')}');
        }
      }
      return 0;
    }

    final names = wanted.isEmpty
        ? suites.keys.where((name) => name != 'e2e').toList()
        : wanted.contains('all')
        ? suites.keys.toList()
        : wanted;
    final unknown = names.where((name) => !suites.containsKey(name));
    if (unknown.isNotEmpty) {
      throw CliException('No suite "${unknown.first}". This project has: ${suites.keys.join(', ')}.');
    }
    if (names.isEmpty) throw CliException('This project has no tests.');

    final results = <String, bool>{};
    for (final name in names) {
      for (final step in suites[name]!) {
        _context.out.writeln('\n== ${step.label}');
        try {
          results[step.label] = await _run(project, name, step) == 0;
        } on CliException catch (e) {
          _context.err.writeln(e.message);
          results[step.label] = false;
        }
      }
    }

    _context.out.writeln('');
    for (final entry in results.entries) {
      _context.out.writeln('${entry.value ? 'passed' : 'FAILED'}  ${entry.key}');
    }
    return results.values.every((passed) => passed) ? 0 : 1;
  }

  Future<int> _run(Project project, String suite, TestStep step) async {
    // The end-to-end tests need the emulators: start them for the run when they
    // are not already up.
    if (suite == 'e2e' && step.executable == 'patrol' && project.emulator != null) {
      if (!await _context.processes.isListening(project.port('firestore'))) {
        final inner = 'cd "${step.directory}" && ${step.executable} ${step.args.join(' ')}';
        final environment = await emulatorEnvironment(_context, project);
        writeEnvFiles(project, environment);
        return runFirebase(_context, project, [
          'emulators:exec',
          '--project',
          project.requireEmulator.projectId,
          inner,
        ], environment: environment);
      }
    }
    return _context.processes.run(step.executable, step.args, workingDirectory: step.directory);
  }
}
