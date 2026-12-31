import 'dart:io';

import 'package:anyhoo_cli/anyhoo_cli.dart';
import 'package:path/path.dart' as p;

class Call {
  Call(this.command, this.workingDirectory, this.environment);
  final String command;
  final String? workingDirectory;
  final Map<String, String>? environment;
}

class FakeProcesses implements Processes {
  final calls = <Call>[];
  final interrupted = <int>[];
  final listening = <int>{};

  /// Command line to what [capture] returns; anything else gives exit code 127.
  final outputs = <String, String>{};

  @override
  Future<int> run(
    String executable,
    List<String> args, {
    String? workingDirectory,
    Map<String, String>? environment,
  }) async {
    calls.add(Call([executable, ...args].join(' '), workingDirectory, environment));
    return 0;
  }

  @override
  Future<ProcessResult> capture(
    String executable,
    List<String> args, {
    String? workingDirectory,
    Map<String, String>? environment,
  }) async {
    final output = outputs[[executable, ...args].join(' ')];
    return output == null ? ProcessResult(0, 127, '', '') : ProcessResult(0, 0, output, '');
  }

  @override
  bool interrupt(int pid) {
    interrupted.add(pid);
    return true;
  }

  @override
  Future<bool> isListening(int port) async => listening.contains(port);

  String? address = '192.168.1.5';

  @override
  Future<String?> lanAddress() async => address;
}

/// A throwaway project on disk and a [Context] pointing at it.
class TestProject {
  TestProject() : root = Directory.systemTemp.createTempSync('anyhoo_cli_test').resolveSymbolicLinksSync();

  final String root;
  final processes = FakeProcesses();
  final out = StringBuffer();
  final err = StringBuffer();

  void write(String path, String content) {
    File(p.join(root, path))
      ..createSync(recursive: true)
      ..writeAsStringSync(content);
  }

  Context context({String? directory, String os = 'linux'}) => Context(
    directory: directory ?? root,
    environment: {'HOME': p.join(root, 'home'), 'PATH': '/usr/bin'},
    out: out,
    err: err,
    processes: processes,
    operatingSystem: os,
    tempDirectory: p.join(root, 'tmp'),
  );

  Future<int> anyhoo(List<String> args, {String os = 'linux'}) => runAnyhoo(args, context(os: os));

  void delete() => Directory(root).deleteSync(recursive: true);
}

const projectYaml = '''
app_directory: apps/app
emulator:
  project: demo-test
  java_version: 21
  env:
    NODE_ENV: development
  functions:
    DART_HTTP_FUNCTION_URL: accept-invite
urls:
  sentry: https://sentry.example
''';

const firebaseJson = '{"emulators": {"ui": {"port": 4100}, "functions": {"port": 5101}, "auth": {}}}';
