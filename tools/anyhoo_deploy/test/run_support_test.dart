import 'dart:convert';
import 'dart:io';

import 'package:anyhoo_deploy/anyhoo_deploy.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import 'support.dart';

void main() {
  group('remoteConfigDrift', () {
    test('identical → no drift, regardless of key order', () {
      final a = {
        'parameters': {
          'x': {'a': 1, 'b': 2}
        },
        'conditions': []
      };
      final b = {
        'parameters': {
          'x': {'b': 2, 'a': 1}
        },
        'conditions': []
      };
      expect(remoteConfigDrift(a, b), isEmpty);
    });
    test('ignores metadata like version and etag', () {
      expect(
          remoteConfigDrift({
            'version': {'versionNumber': '9'},
            'etag': 'x'
          }, {
            'version': {'versionNumber': '1'}
          }),
          isEmpty);
    });
    test('reports added, removed and changed, including conditions', () {
      final drift = remoteConfigDrift({
        'parameters': {'kept': 1, 'added': 2, 'changed': 'new'},
        'conditions': [
          {'name': 'ios', 'expression': 'device.os == "ios"'}
        ],
        'parameterGroups': {
          'g': {'x': 1}
        },
      }, {
        'parameters': {'kept': 1, 'removed': 3, 'changed': 'old'},
        'conditions': [
          {'name': 'ios', 'expression': 'device.os == "IOS"'}
        ],
      });
      expect(drift, [
        'parameter "added" was added in the console',
        'parameter "changed" was changed in the console',
        'parameter "removed" was removed in the console',
        'parameter group "g" was added in the console',
        'condition "ios" was changed in the console',
      ]);
    });
  });

  group('AppDistributionLookup', () {
    late Directory dir;
    late File sa;
    setUp(() {
      dir = Directory.systemTemp.createTempSync('anyhoo_deploy_sa');
      sa = File(p.join(dir.path, 'sa.json'))..writeAsStringSync('{}');
    });
    tearDown(() => dir.deleteSync(recursive: true));

    AppDistributionLookup lookup(MockClient client, [List<String>? log]) =>
        AppDistributionLookup(
            clientFactory: (_) async => client, log: log?.add);

    test('returns the highest build across pages', () async {
      final requested = <Uri>[];
      final client = MockClient((req) async {
        requested.add(req.url);
        if (req.url.queryParameters['pageToken'] == null) {
          return http.Response(
              jsonEncode({
                'releases': [
                  {'buildVersion': '12'},
                  {'buildVersion': '40'}
                ],
                'nextPageToken': 'next',
              }),
              200);
        }
        return http.Response(
            jsonEncode({
              'releases': [
                {'buildVersion': '99'},
                {'buildVersion': '7'}
              ]
            }),
            200);
      });
      final n = await lookup(client).latestBuildNumber(
          firebaseAppId: '1:213133807587:android:abc',
          serviceAccountPath: sa.path);
      expect(n, 99);
      expect(requested.first.path,
          '/v1/projects/213133807587/apps/1:213133807587:android:abc/releases');
    });

    test('no releases yet is 0, not a failure', () async {
      final n = await lookup(MockClient((_) async => http.Response('{}', 200)))
          .latestBuildNumber(
              firebaseAppId: '1:1:android:a', serviceAccountPath: sa.path);
      expect(n, 0);
    });

    test('permission errors and missing credentials give null with a reason',
        () async {
      final log = <String>[];
      expect(
          await lookup(MockClient((_) async => http.Response('no', 403)), log)
              .latestBuildNumber(
                  firebaseAppId: '1:1:android:a', serviceAccountPath: sa.path),
          isNull);
      expect(log.single, contains('403'));
      expect(
          await lookup(MockClient((_) async => http.Response('{}', 200)), log)
              .latestBuildNumber(
                  firebaseAppId: '1:1:android:a',
                  serviceAccountPath: p.join(dir.path, 'missing.json')),
          isNull);
      expect(
          await lookup(MockClient((_) async => http.Response('{}', 200)))
              .latestBuildNumber(
                  firebaseAppId: 'garbage', serviceAccountPath: sa.path),
          isNull);
    });
  });

  group('resolveRequest', () {
    late Directory root;
    late DeployConfig config;
    setUp(() {
      root = Directory.systemTemp.createTempSync('anyhoo_deploy_resolve');
      config = DeployConfig.load('example/deploy.yaml');
      Directory(p.join(root.path, 'apps/app')).createSync(recursive: true);
      File(p.join(root.path, 'apps/app/pubspec.yaml'))
          .writeAsStringSync('name: app\nversion: 1.2.0+95\n');
    });
    tearDown(() => root.deleteSync(recursive: true));

    final git = FakeGit({
      'rev-parse HEAD': 'abcdef0123456789\n',
      'branch --show-current': 'main\n',
    });

    Future<DeployRequest> resolve({
      DeployTarget target = DeployTarget.android,
      TagTrigger? tag,
      String? versionOverride,
      int? latest,
      int? explicit,
      LatestBuildLookup? lookup,
      LatestTestflightBuildLookup? testflightLookup,
      bool withBuildNumber = true,
    }) =>
        resolveRequest(
          config: config,
          root: root.path,
          target: target,
          git: git,
          environment: const BuildEnvironment(),
          now: DateTime.utc(2026, 12, 7),
          tag: tag,
          versionOverride: versionOverride,
          latestBuildOverride: latest,
          explicitBuild: explicit,
          lookup: lookup,
          testflightLookup: testflightLookup,
          resolveBuildNumber: withBuildNumber,
        );

    test('testflight: number from App Store Connect, never a blind guess',
        () async {
      final r = await resolve(
          target: DeployTarget.testflight,
          lookup: null,
          testflightLookup: _FixedTestflightLookup(130));
      expect(r.buildNumber!.value, 131);
      await expectLater(
          resolve(
              target: DeployTarget.testflight,
              testflightLookup: _FixedTestflightLookup(null)),
          throwsA(isA<BuildNumberException>()));
      final e = await resolve(
          target: DeployTarget.testflight,
          explicit: 200,
          testflightLookup: _FixedTestflightLookup(null));
      expect(e.buildNumber!.value, 200);
      await expectLater(
          resolve(
              target: DeployTarget.testflight,
              explicit: 100,
              testflightLookup: _FixedTestflightLookup(130)),
          throwsA(isA<BuildNumberException>()));
    });

    test('macosTestflight: number comes from App Store Connect too', () async {
      final r = await resolve(
          target: DeployTarget.macosTestflight,
          testflightLookup: _FixedTestflightLookup(130));
      expect(r.buildNumber!.value, 131);
      await expectLater(
          resolve(
              target: DeployTarget.macosTestflight,
              testflightLookup: _FixedTestflightLookup(null)),
          throwsA(isA<BuildNumberException>()));
    });

    test('build number = max(latest, pubspec) + 1', () async {
      final r = await resolve(latest: 120);
      expect(r.version.name, '1.2.0');
      expect(r.buildNumber!.value, 121);
      expect(r.versionLabel, '1.2.0+121');
    });

    test('the lookup is used when no override is given', () async {
      final r = await resolve(lookup: _FixedLookup(200));
      expect(r.buildNumber!.value, 201);
    });

    test('a failed lookup falls back with a warning', () async {
      final r = await resolve(lookup: _FixedLookup(null));
      expect(r.buildNumber!.source, BuildNumberSource.fallback);
      expect(r.buildNumber!.warning, isNotNull);
    });

    test('a tag must agree with pubspec', () async {
      expect(
          () => resolve(tag: TagTrigger.tryParse('v1.3.0'), latest: 1),
          throwsA(isA<StateError>().having(
              (e) => e.message, 'message', contains('Bump pubspec first'))));
      final ok = await resolve(
          tag: TagTrigger.tryParse('android_v1.2.0+300'), latest: 1);
      expect(ok.buildNumber!.value, 300);
      expect(ok.buildNumber!.source, BuildNumberSource.explicit);
    });

    test('a tag build number must beat the latest release', () async {
      expect(() => resolve(tag: TagTrigger.tryParse('v1.2.0+50'), latest: 120),
          throwsA(isA<BuildNumberException>()));
    });

    test('web has no build number and skips the lookup', () async {
      final r =
          await resolve(target: DeployTarget.web, lookup: _FixedLookup(5));
      expect(r.buildNumber, isNull);
      expect(r.versionLabel, startsWith('1.2.0+20261207'));
    });

    test('lookup can be deferred until secrets exist', () async {
      final r = await resolve(withBuildNumber: false, lookup: _FixedLookup(5));
      expect(r.buildNumber, isNull);
    });

    test('flavor without the platform is refused', () {
      expect(
          () => resolveRequest(
              config: config,
              root: root.path,
              target: DeployTarget.ios,
              flavorName: 'staging',
              git: git,
              environment: const BuildEnvironment(),
              now: DateTime.utc(2026)),
          throwsArgumentError);
    });
  });

  group('manifest and record', () {
    test('manifest round-trips', () {
      final m = DeployManifest(
        target: 'android',
        flavor: 'prod',
        versionName: '1.2.0',
        buildNumber: 121,
        buildNumberSource: BuildNumberSource.appDistribution,
        commit: 'abc',
        branch: 'main',
        dirty: true,
        createdAt: DateTime.utc(2026, 12, 7, 5, 9),
        toolVersion: anyhooDeployVersion,
        artifact: '/x/app.apk',
        artifactSha256: 'ff',
        warning: 'w',
      );
      final back = DeployManifest.decode(m.encode());
      expect(back.toJson(), m.toJson());
    });

    test('an unknown manifest schema is rejected', () {
      expect(
          () => DeployManifest.decode('{"schema": 99}'), throwsFormatException);
    });

    test('BuildEnvironment reads GitHub variables', () {
      final e = BuildEnvironment.fromMap({
        'GITHUB_ACTIONS': 'true',
        'GITHUB_RUN_ID': '42',
        'GITHUB_REPOSITORY': 'o/r',
      });
      expect(e.ci, isTrue);
      expect(e.source, 'ci');
      expect(e.runUrl, 'https://github.com/o/r/actions/runs/42');
      expect(BuildEnvironment.fromMap({}).source, 'local');
    });
  });

  group('reporters', () {
    test('json: one object per line', () {
      final out = StringBuffer();
      jsonReporter(out)(const DeployEvent(DeployEventType.stepStarted,
          stepId: 'a', title: 'A'));
      expect(jsonDecode(out.toString()),
          {'event': 'stepStarted', 'step': 'a', 'title': 'A'});
    });
    test('text: marks success and failure', () {
      final out = StringBuffer();
      final r = textReporter(out);
      r(const DeployEvent(DeployEventType.stepFinished,
          title: 'Build', status: 'success'));
      r(const DeployEvent(DeployEventType.stepFinished,
          title: 'Upload', status: 'failed', message: 'exit code 1'));
      expect(out.toString(), '✓ Build\n✗ Upload: exit code 1\n');
    });
  });
}

class _FixedLookup implements LatestBuildLookup {
  _FixedLookup(this.value);
  final int? value;
  @override
  Future<int?> latestBuildNumber(
          {required String firebaseAppId,
          required String? serviceAccountPath}) async =>
      value;
}

class _FixedTestflightLookup implements LatestTestflightBuildLookup {
  _FixedTestflightLookup(this.value);
  final int? value;
  @override
  Future<int?> latestBuildNumber({required String bundleId}) async => value;
}
