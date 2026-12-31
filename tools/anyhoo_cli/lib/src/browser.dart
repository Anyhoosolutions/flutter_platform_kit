import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

import 'context.dart';
import 'user_config.dart';

const _macApps = {
  'chrome': 'Google Chrome',
  'edge': 'Microsoft Edge',
  'brave': 'Brave Browser',
  'helium': 'Helium',
  'firefox': 'Firefox',
  'safari': 'Safari',
};
const _linuxExecutables = {
  'chrome': 'google-chrome',
  'edge': 'microsoft-edge',
  'brave': 'brave-browser',
  'helium': 'helium',
  'firefox': 'firefox',
};

/// Where the Chromium browsers list their profiles, below the home directory.
const _profileLists = {
  'macos': {
    'chrome': 'Library/Application Support/Google/Chrome/Local State',
    'edge': 'Library/Application Support/Microsoft Edge/Local State',
    'brave': 'Library/Application Support/BraveSoftware/Brave-Browser/Local State',
    'helium': 'Library/Application Support/net.imput.helium/Local State',
  },
  'linux': {
    'chrome': '.config/google-chrome/Local State',
    'edge': '.config/microsoft-edge/Local State',
    'brave': '.config/BraveSoftware/Brave-Browser/Local State',
    'helium': '.config/net.imput.helium/Local State',
  },
};

Future<int> openUrls(Context context, BrowserChoice choice, List<String> urls) async {
  // A profile on its own means Chrome.
  final browser = choice.browser ?? (choice.profile == null ? null : 'chrome');
  final profile = choice.profile;
  if (browser == 'safari' && profile != null) {
    throw CliException('Safari profiles cannot be chosen from the command line. Leave the profile out.');
  }

  if (browser == null) return _openWithSystem(context, urls);

  final profileArgs = [
    if (profile != null)
      ...browser == 'firefox'
          ? ['-P', profile]
          : ['--profile-directory=${_profileDirectory(context, browser, profile)}'],
  ];
  switch (context.operatingSystem) {
    case 'macos':
      final app = _macApps[browser]!;
      return context.processes.run('open', [
        if (profileArgs.isEmpty) ...['-a', app, ...urls] else ...['-na', app, '--args', ...profileArgs, ...urls],
      ]);
    case 'linux':
      final executable = _linuxExecutables[browser];
      if (executable == null) throw CliException('$browser is not available on Linux.');
      return context.processes.run(executable, [...profileArgs, ...urls]);
    default:
      throw CliException('Choosing a browser is only supported on macOS and Linux.');
  }
}

Future<int> _openWithSystem(Context context, List<String> urls) async {
  if (context.operatingSystem == 'macos') return context.processes.run('open', urls);
  var code = 0;
  for (final url in urls) {
    final result = context.operatingSystem == 'windows'
        ? await context.processes.run('rundll32', ['url.dll,FileProtocolHandler', url])
        : await context.processes.run('xdg-open', [url]);
    if (result != 0) code = result;
  }
  return code;
}

/// Chromium takes a profile's folder ("Profile 2"), not the name it shows.
String _profileDirectory(Context context, String browser, String profile) {
  final home = context.environment['HOME'];
  final list = _profileLists[context.operatingSystem]?[browser];
  if (home == null || list == null) return profile;
  final state = File(p.join(home, list));
  if (!state.existsSync()) return profile;
  try {
    final json = jsonDecode(state.readAsStringSync()) as Map<String, Object?>;
    final cache = (json['profile'] as Map<String, Object?>)['info_cache'] as Map<String, Object?>;
    for (final entry in cache.entries) {
      if ((entry.value as Map<String, Object?>)['name'] == profile) return entry.key;
    }
  } on Object catch (e) {
    context.err.writeln('Could not read the browser profiles: $e');
  }
  return profile;
}
