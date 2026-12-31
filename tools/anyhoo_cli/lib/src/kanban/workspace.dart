import '../context.dart';
import '../user_config.dart';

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

/// The checkouts listed in the user's config.
List<String> workspaceProjects(Context context) {
  final config = UserConfig.load(context);
  if (config.projects.isEmpty) {
    throw CliException('List your checkouts in ${config.path}:\n\nprojects:\n  - ~/dev/glimpseandnudge');
  }
  return config.projects.keys.toList();
}
