import 'package:args/command_runner.dart';

import '../browser.dart';
import '../context.dart';
import '../kanban/workspace.dart';
import '../project.dart';
import '../user_config.dart';

/// Name to URL: what can be worked out from the project, then `urls:` from
/// project.yaml (which wins on a clash).
Future<Map<String, String>> projectUrls(Context context, Project project) async {
  final urls = <String, String>{};
  for (final entry in project.firebaseProjects.entries) {
    final name = project.firebaseProjects.length == 1 ? 'console' : 'console-${entry.key}';
    urls[name] = 'https://console.firebase.google.com/project/${entry.value}/overview';
  }
  if (project.ports['ui'] case final port?) urls['emulator'] = 'http://localhost:$port';

  final remote = await context.processes.capture('git', [
    'remote',
    'get-url',
    'origin',
  ], workingDirectory: project.root);
  final repository = RegExp(r'github\.com[:/]([^/]+/[^/]+?)(?:\.git)?/?$').firstMatch('${remote.stdout}'.trim());
  if (remote.exitCode == 0 && repository != null) {
    urls['prs'] = 'https://github.com/${repository.group(1)}/pulls';
  }
  return {...urls, ...project.urls};
}

class OpenCommand extends Command<int> {
  OpenCommand(this._context) {
    argParser
      ..addFlag('list', abbr: 'l', help: 'List the URLs without opening them.', negatable: false)
      ..addOption('browser', abbr: 'b', allowed: browsers, help: 'Instead of the one in your config.')
      ..addOption('profile', abbr: 'p', help: 'Browser profile, by name or folder.');
  }

  final Context _context;

  @override
  String get name => 'open';

  @override
  String get description => "Open the project's websites: all of them, or the ones named.";

  @override
  String get invocation => 'anyhoo open [name...]';

  @override
  Future<int> run() async {
    final project = Project.load(_context.directory);
    final urls = await projectUrls(_context, project);
    final wanted = argResults!.rest;

    if (argResults!.flag('list')) {
      final width = urls.keys.fold(0, (w, k) => k.length > w ? k.length : w);
      for (final entry in urls.entries) {
        _context.out.writeln('${entry.key.padRight(width)}  ${entry.value}');
      }
      return 0;
    }

    final selected = <String>[];
    for (final name in wanted) {
      // `console` means the console of the default flavor.
      final url = urls[name] ?? (name == 'console' ? urls['console-${project.defaultFlavor}'] : null);
      if (url == null) throw CliException('No URL called "$name". Known: ${urls.keys.join(', ')}.');
      selected.add(url);
    }
    if (wanted.isEmpty) selected.addAll(urls.values);
    if (selected.isEmpty) throw CliException('This project has no URLs.');

    if (project.browserProfile != null) {
      _context.err.writeln('`browser_profile` in project.yaml is no longer used: set `profile` in ~/.config/anyhoo.');
    }
    // Worktrees count as their main checkout.
    final config = UserConfig.load(_context);
    final checkout = await mainCheckout(_context, project.root) ?? project.root;
    final choice = config
        .browserFor(checkout)
        .override(BrowserChoice(browser: argResults!.option('browser'), profile: argResults!.option('profile')));
    return openUrls(_context, choice, selected);
  }
}
