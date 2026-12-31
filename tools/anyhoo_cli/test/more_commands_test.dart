import 'dart:convert';
import 'dart:io';

import 'package:anyhoo_cli/src/data/emulator_data.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import 'support.dart';

void main() {
  late TestProject project;

  setUp(() {
    project = TestProject()
      ..write(
        '.anyhoo/project.yaml',
        '$projectYaml\ncommands:\n  hello: echo hello\nrun:\n  devices:\n    phone: ABC\n',
      )
      ..write('firebase.json', firebaseJson)
      ..write('apps/app/pubspec.yaml', 'dependencies:\n  flutter:\n    sdk: flutter\n')
      ..write('apps/app/test/a_test.dart', '')
      ..write('apps/app/config/emulator.json', '{}')
      ..write('rules-tests/package.json', '{"scripts": {"test": "vitest"}}');
  });
  tearDown(() => project.delete());

  List<String> commands() => [for (final call in project.processes.calls) call.command];

  group('test', () {
    test('runs every suite but e2e and excludes goldens', () async {
      project.write('apps/app/patrol_test/a_test.dart', '');
      expect(await project.anyhoo(['test']), 0);
      expect(commands(), ['flutter test --exclude-tags=golden', 'npm test']);
      expect('${project.out}', contains('passed  rules (rules-tests)'));
    });

    test('e2e starts the emulators when they are not running', () async {
      project.write('apps/app/patrol_test/a_test.dart', '');
      await project.anyhoo(['test', 'e2e']);
      expect(commands().single, startsWith('firebase emulators:exec --project demo-test'));
    });

    test('tests in project.yaml replace a suite', () async {
      project.write('.anyhoo/project.yaml', '$projectYaml\ntests:\n  unit: melos test\n');
      await project.anyhoo(['test', 'unit']);
      expect(commands(), ['bash -c melos test']);
    });

    test('an unknown suite names the known ones', () async {
      expect(await project.anyhoo(['test', 'nope']), 1);
      expect('${project.err}', contains('unit, rules'));
    });
  });

  group('run', () {
    test('web uses the emulator config', () async {
      await project.anyhoo(['run', 'web']);
      expect(
        commands().single,
        'flutter run -d chrome -t lib/app/main/main.dart --dart-define-from-file=config/emulator.json',
      );
    });

    test('android writes this machine\'s address and resolves a device name', () async {
      await project.anyhoo(['run', 'android', '-d', 'phone']);
      expect(commands().single, contains('-d ABC'));
      expect(commands().single, contains('--dart-define-from-file=config/emulator.local.json'));
      final written = File(p.join(project.root, 'apps/app/config/emulator.local.json')).readAsStringSync();
      expect(jsonDecode(written), {'EMULATOR_HOST': '192.168.1.5'});
    });

    test('android picks the only connected device', () async {
      project.processes.outputs['adb devices'] = 'List of devices attached\nXYZ\tdevice\n\n';
      await project.anyhoo(['run', 'android']);
      expect(commands().single, contains('-d XYZ'));
    });
  });

  test('script passes its arguments on', () async {
    await project.anyhoo(['script', 'hello', '--loud']);
    expect(commands(), ['bash -c echo hello "\$@" hello --loud']);
  });

  group('new', () {
    const options = [
      '--display-name', 'My App', '--firebase-project', 'p', '--firebase-staging-project', 's', //
      '--emulator-port-start', '30000', '--ios-team-id', 'T',
    ];

    setUp(() {
      project
        ..write('central/templates/anyhoo_app_starter/pubspec.yaml', 'name: x\n')
        ..write('central/templates/anyhoo_app_starter/.gitignore', 'x\n')
        ..write('central/templates/anyhoo_app_starter/build/out.txt', 'x')
        ..write('home/.anyhoocentral/repo_root', '${project.root}/central\n');
    });

    test('copies the template without build output and renames it', () async {
      expect(await project.anyhoo(['new', 'my_app', ...options]), 0);
      final app = p.join(project.root, 'my_app');
      expect(File(p.join(app, '.gitignore')).existsSync(), isTrue);
      expect(Directory(p.join(app, 'build')).existsSync(), isFalse);
      expect(commands().single, startsWith('dart run tool/rename_app.dart rename --app-name my_app'));
      expect(project.processes.calls.single.workingDirectory, app);
    });

    test('refuses a directory that is not empty', () async {
      project.write('my_app/keep.txt', '');
      expect(await project.anyhoo(['new', 'my_app', ...options]), 1);
      expect(commands(), isEmpty);
    });
  });

  group('each', () {
    setUp(() => project.write('home/.config/anyhoo/workspace.yaml', 'projects:\n  - ${project.root}\n'));

    test('runs a command in every project', () async {
      expect(await project.anyhoo(['each', 'goldens', 'check']), 0);
      expect(commands().single, startsWith('flutter test'));
    });

    test('runs a shell command with --shell', () async {
      await project.anyhoo(['each', '--shell', 'git', 'status']);
      expect(commands(), ['git status']);
    });

    test('never deploys across projects', () async {
      expect(await project.anyhoo(['each', 'deploy', 'release']), 1);
      expect(commands(), isEmpty);
    });
  });

  test('exported data can be imported into another project', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final posted = <String, Object?>{};
    server.listen((request) async {
      final body = await utf8.decoder.bind(request).join();
      final path = request.uri.path;
      Object reply = <String, Object?>{};
      if (path.endsWith('accounts:batchGet')) {
        reply = {
          'users': [
            {'localId': 'u1'},
          ],
        };
      } else if (path.endsWith('/documents:listCollectionIds')) {
        reply = {
          'collectionIds': ['users'],
        };
      } else if (path.endsWith('/documents/users')) {
        // A parent that was never written, with a subcollection.
        reply = {
          'documents': [
            {'name': 'projects/a/databases/(default)/documents/users/u1'},
          ],
        };
      } else if (path.endsWith('/users/u1:listCollectionIds')) {
        reply = {
          'collectionIds': ['notes'],
        };
      } else if (path.endsWith('/users/u1/notes')) {
        reply = {
          'documents': [
            {
              'name': 'projects/a/databases/(default)/documents/users/u1/notes/n',
              'fields': {
                'title': {'stringValue': 'hi'},
              },
            },
          ],
        };
      } else if (request.method == 'POST' && !path.endsWith(':listCollectionIds')) {
        posted[path.split(':').last] = jsonDecode(body);
      }
      request.response.write(jsonEncode(reply));
      await request.response.close();
    });
    addTearDown(() => server.close(force: true));

    final directory = Directory(p.join(project.root, 'json'));
    final data = EmulatorData(projectId: 'b', authPort: server.port, firestorePort: server.port, log: (_) {});
    addTearDown(data.close);
    await data.exportTo(directory);
    await data.importUsers(File(p.join(directory.path, 'auth-users.json')));
    await data.importDocuments(File(p.join(directory.path, 'firestore.json')));

    expect((posted['batchCreate']! as Map)['users'], [
      {'localId': 'u1'},
    ]);
    final writes = (posted['commit']! as Map)['writes'] as List<Object?>;
    final update = (writes.single! as Map)['update'] as Map;
    expect(update['name'], 'projects/b/databases/(default)/documents/users/u1/notes/n');
  });
}
