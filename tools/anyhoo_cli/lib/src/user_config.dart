import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:yaml/yaml.dart';

import 'context.dart';

const browsers = ['chrome', 'firefox', 'edge', 'brave', 'helium', 'safari'];

class BrowserChoice {
  const BrowserChoice({this.browser, this.profile});

  /// One of [browsers]; null for the system's default.
  final String? browser;

  /// The profile as the browser shows it, or its folder name.
  final String? profile;

  /// [other] on top of this one. A profile belongs to its browser, so it is
  /// dropped when [other] picks a different browser without naming one.
  BrowserChoice override(BrowserChoice other) {
    final changesBrowser = other.browser != null && other.browser != browser && browser != null;
    return BrowserChoice(
      browser: other.browser ?? browser,
      profile: other.profile ?? (changesBrowser ? null : profile),
    );
  }
}

/// The user's own settings, `~/.config/anyhoo/config.yaml`: which browser to
/// use and where the checkouts are.
class UserConfig {
  const UserConfig({required this.path, required this.browser, required this.projects});

  static String pathFor(Context context, [String name = 'config.yaml']) {
    final home = context.environment['HOME'] ?? context.environment['USERPROFILE'] ?? '';
    return p.join(home, '.config', 'anyhoo', name);
  }

  static UserConfig load(Context context) {
    var file = File(pathFor(context));
    // The name it had when it only listed projects.
    if (!file.existsSync()) {
      final old = File(pathFor(context, 'workspace.yaml'));
      if (old.existsSync()) file = old;
    }
    if (!file.existsSync()) return UserConfig(path: file.path, browser: const BrowserChoice(), projects: const {});

    final Object? yaml;
    try {
      yaml = loadYaml(file.readAsStringSync());
    } on YamlException catch (e) {
      throw CliException('${file.path}: ${e.message}');
    }
    if (yaml == null) return UserConfig(path: file.path, browser: const BrowserChoice(), projects: const {});
    if (yaml is! Map) throw CliException('${file.path}: expected a map.');
    _checkKeys(yaml, file.path, {'browser', 'profile', 'projects'});

    final home = context.environment['HOME'] ?? context.environment['USERPROFILE'] ?? '';
    final list = yaml['projects'] ?? const <Object?>[];
    if (list is! List) throw CliException('${file.path}: `projects:` must be a list.');
    final projects = <String, BrowserChoice>{};
    for (final entry in list) {
      var checkout = entry;
      var choice = const BrowserChoice();
      if (entry is Map) {
        _checkKeys(entry, file.path, {'path', 'browser', 'profile'});
        checkout = entry['path'];
        choice = _choice(entry, file.path);
      }
      if (checkout is! String) throw CliException('${file.path}: every project needs a path.');
      projects[p.normalize(checkout.replaceFirst(RegExp('^~'), home))] = choice;
    }
    return UserConfig(path: file.path, browser: _choice(yaml, file.path), projects: projects);
  }

  final String path;

  /// The default browser and profile.
  final BrowserChoice browser;

  /// Checkout to what it changes about [browser].
  final Map<String, BrowserChoice> projects;

  /// The browser for the project checked out at [root].
  BrowserChoice browserFor(String root) {
    for (final entry in projects.entries) {
      if (p.equals(entry.key, root)) return browser.override(entry.value);
    }
    return browser;
  }

  static BrowserChoice _choice(Map<Object?, Object?> map, String path) {
    final browser = map['browser']?.toString();
    if (browser != null && !browsers.contains(browser)) {
      throw CliException('$path: unknown browser "$browser". Known: ${browsers.join(', ')}.');
    }
    return BrowserChoice(browser: browser, profile: map['profile']?.toString());
  }

  static void _checkKeys(Map<Object?, Object?> map, String path, Set<String> known) {
    final unknown = map.keys.where((key) => !known.contains(key));
    if (unknown.isNotEmpty) {
      throw CliException('$path: unknown key "${unknown.first}". Known keys: ${known.join(', ')}.');
    }
  }
}
