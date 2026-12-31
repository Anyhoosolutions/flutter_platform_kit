import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:path/path.dart' as p;

import '../context.dart';
import '../kanban/workspace.dart';

const templatePath = 'templates/anyhoo_app_starter';
const _skipped = {'build', '.dart_tool', '.git', 'Pods', '.symlinks', 'node_modules'};

/// The anyhoocentral checkout that holds the app template: the same places
/// Anyhoo Central looks in, then the workspace.
String findTemplate(Context context) {
  final home = context.environment['HOME'] ?? '';
  final pointer = File(p.join(home, '.anyhoocentral', 'repo_root'));
  final candidates = [
    context.environment['ANYHOOCENTRAL_REPO_ROOT'],
    if (pointer.existsSync()) pointer.readAsStringSync().trim(),
  ];
  try {
    candidates.addAll(workspaceProjects(context));
  } on CliException {
    // No workspace file: the other places are enough.
  }
  for (final root in candidates) {
    if (root == null || root.isEmpty) continue;
    final template = p.join(root, templatePath);
    if (File(p.join(template, 'pubspec.yaml')).existsSync()) return template;
  }
  throw CliException('Could not find $templatePath. Set ANYHOOCENTRAL_REPO_ROOT to your anyhoocentral checkout.');
}

void _copy(Directory from, Directory to) {
  to.createSync(recursive: true);
  for (final entity in from.listSync(followLinks: false)) {
    final name = p.basename(entity.path);
    if (_skipped.contains(name)) continue;
    final target = p.join(to.path, name);
    if (entity is Directory) {
      _copy(entity, Directory(target));
    } else if (entity is File) {
      entity.copySync(target);
    } else if (entity is Link) {
      Link(target).createSync(entity.targetSync());
    }
  }
}

class NewCommand extends Command<int> {
  NewCommand(this._context) {
    argParser
      ..addOption('display-name', help: 'What people see.', mandatory: true)
      ..addOption('firebase-project', help: 'Production Firebase project id.', mandatory: true)
      ..addOption('firebase-staging-project', help: 'Staging Firebase project id.', mandatory: true)
      ..addOption('emulator-port-start', help: 'First of the emulator ports.', mandatory: true)
      ..addOption('ios-team-id', help: 'Apple developer team.', mandatory: true)
      ..addOption('name', help: 'Package name. Default: the folder name.')
      ..addOption('org', defaultsTo: 'com.anyhoosolutions');
  }

  final Context _context;

  @override
  String get name => 'new';

  @override
  String get description => 'Create an app from the Anyhoo starter template.';

  @override
  String get invocation => 'anyhoo new <folder> [options]';

  @override
  Future<int> run() async {
    final args = argResults!;
    final folder = args.rest.singleOrNull;
    if (folder == null) usageException('Give the folder for the new app.');
    final missing = argParser.options.values.where((o) => o.mandatory && !args.wasParsed(o.name));
    if (missing.isNotEmpty) usageException('Missing --${missing.first.name}.');

    final destination = Directory(p.normalize(p.join(_context.directory, folder)));
    final appName = args.option('name') ?? p.basename(destination.path);
    if (!RegExp(r'^[a-z][a-z0-9_]*$').hasMatch(appName)) {
      throw CliException('"$appName" is not a Dart package name (a-z, 0-9, _). Pass --name.');
    }
    final port = args.option('emulator-port-start')!;
    if (int.tryParse(port) == null) usageException('--emulator-port-start must be a number.');
    if (destination.existsSync() && destination.listSync().isNotEmpty) {
      throw CliException('${destination.path} is not empty. Nothing was copied.');
    }

    final template = findTemplate(_context);
    if (p.isWithin(template, destination.path)) throw CliException('The new app cannot be inside the template.');
    _copy(Directory(template), destination);
    _context.out.writeln('Copied the starter to ${destination.path}');

    final package = '${args.option('org')}.$appName';
    final code = await _context.processes.run('dart', [
      'run',
      'tool/rename_app.dart',
      'rename',
      '--app-name',
      appName,
      for (final option in ['--android-package', '--ios-package', '--macos-package']) ...[option, package],
      '--display-name',
      args.option('display-name')!,
      '--emulator-port-start',
      port,
      '--firebase-project',
      args.option('firebase-project')!,
      '--firebase-staging-project',
      args.option('firebase-staging-project')!,
      '--ios-team-id',
      args.option('ios-team-id')!,
    ], workingDirectory: destination.path);
    if (code == 0) {
      _context.out.writeln('Next: docs/starting_a_new_app.md in the new app.');
    }
    return code;
  }
}
