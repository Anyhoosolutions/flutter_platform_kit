import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:yaml/yaml.dart';

import '../context.dart';

/// The main checkout of the repository around [directory], so a board is never
/// read from or written to a git worktree. Null outside a repository.
Future<String?> mainCheckout(Context context, String directory) async {
  final result = await context.processes.capture('git', [
    'worktree',
    'list',
    '--porcelain',
  ], workingDirectory: directory);
  if (result.exitCode != 0) return null;
  final first = '${result.stdout}'.split('\n').first;
  return first.startsWith('worktree ') ? first.substring('worktree '.length).trim() : null;
}

/// The projects listed in `~/.config/anyhoo/workspace.yaml`.
List<String> workspaceProjects(Context context) {
  final home = context.environment['HOME'] ?? context.environment['USERPROFILE'] ?? '';
  final file = File(p.join(home, '.config', 'anyhoo', 'workspace.yaml'));
  if (!file.existsSync()) {
    throw CliException('No ${file.path}. List your checkouts in it:\n\nprojects:\n  - ~/dev/glimpseandnudge');
  }
  final Object? yaml;
  try {
    yaml = loadYaml(file.readAsStringSync());
  } on YamlException catch (e) {
    throw CliException('${file.path}: ${e.message}');
  }
  final projects = yaml is Map ? yaml['projects'] : null;
  if (projects is! List) throw CliException('${file.path}: expected a `projects:` list.');
  return [for (final entry in projects) p.normalize('$entry'.replaceFirst(RegExp('^~'), home))];
}
