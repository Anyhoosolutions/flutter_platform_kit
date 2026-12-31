import 'dart:convert';
import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:path/path.dart' as p;

import '../context.dart';
import '../project.dart';

const _platforms = {'web': 'chrome', 'macos': 'macos', 'android': null, 'ios': null};

class RunCommand extends Command<int> {
  RunCommand(this._context) {
    argParser
      ..addOption('device', abbr: 'd', help: 'A device id, or a name from run.devices.')
      ..addOption('config', help: 'config/<name>.json to build with.', defaultsTo: 'emulator');
  }

  final Context _context;

  @override
  String get name => 'run';

  @override
  String get description => 'Run the app, against the emulators by default.';

  @override
  String get invocation => 'anyhoo run <${_platforms.keys.join('|')}> [-- flutter arguments]';

  @override
  Future<int> run() async {
    final args = argResults!;
    final platform = args.rest.firstOrNull;
    if (platform == null || !_platforms.containsKey(platform)) {
      usageException('Say where: ${_platforms.keys.join(', ')}.');
    }
    final project = Project.load(_context.directory);
    final config = args.option('config')!;
    final device = args.option('device');
    final serial = device == null
        ? _platforms[platform] ?? await _onlyDevice(platform)
        : project.devices[device] ?? device;

    final defines = <String>[];
    if (File(p.join(project.appPath, 'config', '$config.json')).existsSync()) {
      defines.add('config/$config.json');
    } else if (args.wasParsed('config')) {
      throw CliException('No config/$config.json in ${project.appDirectory}.');
    }
    // A phone can't reach this machine's 127.0.0.1.
    if (config == 'emulator' && (platform == 'android' || platform == 'ios')) {
      final address = await _context.processes.lanAddress();
      if (address == null) throw CliException('No network address found. Join the same network as the phone.');
      File(p.join(project.appPath, 'config', 'emulator.local.json'))
        ..createSync(recursive: true)
        ..writeAsStringSync('${jsonEncode({'EMULATOR_HOST': address})}\n');
      defines.add('config/emulator.local.json');
    }

    return _context.processes.run('flutter', [
      'run',
      if (serial != null) ...['-d', serial],
      '-t',
      project.runTarget,
      for (final file in defines) '--dart-define-from-file=$file',
      ...args.rest.skip(1),
    ], workingDirectory: project.appPath);
  }

  /// The connected Android device; null (flutter asks) for iOS.
  Future<String?> _onlyDevice(String platform) async {
    if (platform != 'android') return null;
    final result = await _context.processes.capture('adb', ['devices']);
    final serials = [
      for (final line in '${result.stdout}'.split('\n').skip(1))
        if (line.trim().split(RegExp(r'\s+')) case [final serial, 'device']) serial,
    ];
    if (serials.length == 1) return serials.single;
    throw CliException(
      serials.isEmpty ? 'No Android device is connected.' : 'Pass -d; connected: ${serials.join(', ')}.',
    );
  }
}
