import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import 'support.dart';

void main() {
  late TestProject project;

  setUp(() {
    project = TestProject()
      ..write('.anyhoo/project.yaml', projectYaml)
      ..write('firebase.json', firebaseJson)
      ..write('apps/app/test/goldens/a_test.dart', '');
  });
  tearDown(() => project.delete());

  group('emulator', () {
    test('start builds function URLs from the ports in firebase.json', () async {
      expect(await project.anyhoo(['emulator', 'start']), 0);
      final call = project.processes.calls.single;
      expect(call.command, 'firebase emulators:start --project demo-test');
      expect(call.workingDirectory, project.root);
      expect(call.environment, {
        'NODE_ENV': 'development',
        'DART_HTTP_FUNCTION_URL': 'http://127.0.0.1:5101/demo-test/us-central1/accept-invite',
      });
    });

    test('start sets JAVA_HOME on macOS', () async {
      project.processes.outputs['/usr/libexec/java_home -v 21'] = '/jdk21\n';
      expect(await project.anyhoo(['emulator', 'start'], os: 'macos'), 0);
      final environment = project.processes.calls.single.environment!;
      expect(environment['JAVA_HOME'], '/jdk21');
      expect(environment['PATH'], '/jdk21/bin:/usr/bin');
    });

    test('start imports relative to the current directory and passes extra arguments on', () async {
      await project.anyhoo(['emulator', 'start', '--import', 'data', '--export-on-exit', '--', '--only', 'auth']);
      expect(
        project.processes.calls.single.command,
        'firebase emulators:start --project demo-test --import ${p.join(project.root, 'data')} '
        '--export-on-exit --only auth',
      );
    });

    test('stop signals the process named by the hub locator', () async {
      project.write('tmp/hub-demo-test.json', '{"pid": 4242}');
      expect(await project.anyhoo(['emulator', 'stop']), 0);
      expect(project.processes.interrupted, [4242]);
    });

    test('stop does nothing when no emulators run', () async {
      expect(await project.anyhoo(['emulator', 'stop']), 0);
      expect(project.processes.interrupted, isEmpty);
      expect('${project.out}', contains('No emulators'));
    });

    test('status lists ports, using the default for one without', () async {
      project.processes.listening.add(5101);
      expect(await project.anyhoo(['emulator', 'status']), 0);
      expect('${project.out}', contains('functions  5101  running'));
      expect('${project.out}', contains('auth       9099  -'));
    });
  });

  test('start writes env files and runs the pinned firebase-tools', () async {
    project
      ..write('.anyhoo/project.yaml', '''
emulator:
  project: demo-test
  firebase_tools: 16.0.1
  functions:
    URL: f
  env_files:
    triggers/.env.demo-test: [URL]
''')
      ..write('triggers/.env.local', 'URL=old');
    expect(await project.anyhoo(['emulator', 'start']), 0);
    expect(project.processes.calls.single.command, 'npx -y firebase-tools@16.0.1 emulators:start --project demo-test');
    expect(
      File(p.join(project.root, 'triggers/.env.demo-test')).readAsStringSync(),
      'URL=http://127.0.0.1:5101/demo-test/us-central1/f\n',
    );
    expect(File(p.join(project.root, 'triggers/.env.local')).existsSync(), isFalse);
  });

  group('goldens', () {
    test('update is scoped to test/goldens', () async {
      await project.anyhoo(['goldens', 'update']);
      final call = project.processes.calls.single;
      expect(call.command, 'flutter test test/goldens --update-goldens --tags=golden');
      expect(call.workingDirectory, p.join(project.root, 'apps', 'app'));
    });

    test('check does not update', () async {
      await project.anyhoo(['goldens', 'check']);
      expect(project.processes.calls.single.command, 'flutter test test/goldens --tags=golden');
    });
  });

  group('open', () {
    setUp(() {
      project.write(
        '.anyhoo/deploy.yaml',
        'default_flavor: staging\nflavors:\n  staging:\n    firebase_project_id: a-staging\n'
            '  prod:\n    firebase_project_id: a\n',
      );
      project.processes.outputs['git remote get-url origin'] = 'git@github.com:org/repo.git\n';
    });

    test('lists derived and configured URLs', () async {
      expect(await project.anyhoo(['open', '--list']), 0);
      expect('${project.out}', contains('console-prod'));
      expect('${project.out}', contains('http://localhost:4100'));
      expect('${project.out}', contains('https://github.com/org/repo/pulls'));
      expect('${project.out}', contains('https://sentry.example'));
    });

    test('console means the default flavor', () async {
      await project.anyhoo(['open', 'console']);
      expect(
        project.processes.calls.single.command,
        'xdg-open https://console.firebase.google.com/project/a-staging/overview',
      );
    });

    test('unknown names are reported with the known ones', () async {
      expect(await project.anyhoo(['open', 'nope']), 1);
      expect('${project.err}', contains('sentry'));
    });
  });

  test('an unknown config key is an error', () async {
    project.write('.anyhoo/project.yaml', 'emulatr: {}\n');
    expect(await project.anyhoo(['emulator', 'start']), 1);
    expect('${project.err}', contains('unknown key "emulatr"'));
  });

  test('doctor fails when a required tool is missing', () async {
    expect(await project.anyhoo(['doctor']), 1);
    expect('${project.out}', contains('FAIL  flutter'));
  });
}
