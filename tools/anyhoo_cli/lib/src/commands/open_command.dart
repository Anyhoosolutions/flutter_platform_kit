import 'dart:convert';
import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:path/path.dart' as p;

import '../context.dart';
import '../project.dart';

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
    argParser.addFlag('list', abbr: 'l', help: 'List the URLs without opening them.', negatable: false);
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

    switch (_context.operatingSystem) {
      case 'macos':
        final profile = _chromeProfileDirectory(project.browserProfile);
        final code = await _context.processes.run('open', [
          if (profile != null) ...['-na', 'Google Chrome', '--args', '--profile-directory=$profile'],
          ...selected,
        ]);
        return code;
      case 'windows':
        for (final url in selected) {
          await _context.processes.run('rundll32', ['url.dll,FileProtocolHandler', url]);
        }
      default:
        for (final url in selected) {
          await _context.processes.run('xdg-open', [url]);
        }
    }
    return 0;
  }

  /// Chrome takes a profile's folder ("Profile 2"), not the name it shows.
  String? _chromeProfileDirectory(String? profile) {
    final home = _context.environment['HOME'];
    if (profile == null || home == null) return profile;
    final state = File(p.join(home, 'Library', 'Application Support', 'Google', 'Chrome', 'Local State'));
    if (!state.existsSync()) return profile;
    try {
      final json = jsonDecode(state.readAsStringSync()) as Map<String, Object?>;
      final cache = (json['profile'] as Map<String, Object?>)['info_cache'] as Map<String, Object?>;
      for (final entry in cache.entries) {
        if ((entry.value as Map<String, Object?>)['name'] == profile) return entry.key;
      }
    } on Object catch (e) {
      _context.err.writeln('Could not read the Chrome profiles: $e');
    }
    return profile;
  }
}
