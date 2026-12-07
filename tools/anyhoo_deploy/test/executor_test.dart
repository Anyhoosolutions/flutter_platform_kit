import 'dart:convert';
import 'dart:io';

import 'package:anyhoo_deploy/anyhoo_deploy.dart';
import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import 'support.dart';

void main() {
  late Directory root;
  late DeployConfig config;
  late FakeRunner runner;
  late List<DeployEvent> events;

  const git = GitInfo(
      commit: 'abcdef0123456789abcdef0123456789abcdef01',
      branch: 'main',
      dirty: false);
  final now = DateTime.utc(2026, 12, 7, 5, 9);

  setUp(() {
    root = Directory.systemTemp.createTempSync('anyhoo_deploy_exec');
    config = DeployConfig.load('example/deploy.yaml');
    runner = FakeRunner();
    events = [];
    File(p.join(root.path, 'firebase.json')).writeAsStringSync(jsonEncode({
      'hosting': [
        {'target': 'main', 'public': 'apps/app/build/web'},
        {'target': 'docs', 'public': 'docs/build'},
      ],
    }));
    File(p.join(root.path, 'remoteconfig.template.json'))
        .writeAsStringSync('{}');
  });
  tearDown(() => root.deleteSync(recursive: true));

  DeployPlan planFor(DeployTarget t,
          {String flavor = 'prod', int? build, BuildEnvironment? env}) =>
      buildPlan(
        config,
        DeployRequest(
          target: t,
          flavor: config.flavor(flavor),
          version: AppVersion.parse('1.2.3'),
          buildNumber: build == null
              ? null
              : BuildNumber(build, BuildNumberSource.explicit),
          git: git,
          now: now,
          environment: env ?? const BuildEnvironment(),
        ),
      );

  Executor executor({
    FakeGit? fakeGit,
    Map<String, String> processEnv = const {},
    bool force = false,
    String? notes,
  }) =>
      Executor(
        root: root.path,
        git: fakeGit ?? FakeGit(),
        runner: runner,
        emit: events.add,
        processEnvironment: processEnv,
        decryptScript: '/kit/sops_secrets/decrypt-secrets.sh',
        notesOverride: notes,
        force: force,
        clock: () => now,
      );

  void fakeBuildOutputs() {
    runner.onRun = (cmd, cwd) {
      if (cmd.join(' ').contains('flutter build web')) {
        Directory(p.join(cwd, 'build/web')).createSync(recursive: true);
      }
      if (cmd.join(' ').contains('flutter build apk')) {
        final f = File(
            p.join(cwd, 'build/app/outputs/flutter-apk/app-prod-release.apk'));
        f.createSync(recursive: true);
        f.writeAsBytesSync([1, 2, 3]);
      }
    };
  }

  test('android release: build, upload the built apk, tag, record', () async {
    fakeBuildOutputs();
    final plan = planFor(DeployTarget.android, build: 46);
    final result = await executor().run(plan, plan.steps);

    expect(result.success, isTrue,
        reason: '${result.failedStep}: ${result.error}');
    final cmds = runner.joined;
    final apk = p.join(root.path,
        'apps/app/build/app/outputs/flutter-apk/app-prod-release.apk');
    expect(
        cmds.any((c) => c
            .startsWith('/kit/sops_secrets/decrypt-secrets.sh --tags android')),
        isTrue);
    expect(
        cmds.any((c) =>
            c.startsWith('flutter build apk') &&
            c.contains('--build-number 46')),
        isTrue);
    expect(
        cmds.any(
            (c) => c.startsWith('firebase appdistribution:distribute $apk')),
        isTrue);
    expect(
        cmds.any((c) => c.startsWith(
            'git tag -a deployed/android/prod/1.2.3+46 abcdef0123')),
        isTrue);
    expect(cmds.last, 'git push origin deployed/android/prod/1.2.3+46');

    // flutter ran inside the app directory; git at the root
    final buildIdx = cmds.indexWhere((c) => c.startsWith('flutter build'));
    expect(runner.workingDirectories[buildIdx], p.join(root.path, 'apps/app'));
    // service account path made absolute for firebase
    final up = cmds.indexWhere((c) => c.startsWith('firebase appdistribution'));
    expect(runner.environments[up]['GOOGLE_APPLICATION_CREDENTIALS'],
        p.join(root.path, 'firebase_service_account.json'));

    final record = result.record!;
    expect(record.status, 'success');
    expect(record.versionLabel, '1.2.3+46');
    expect(record.artifactSha256, sha256.convert([1, 2, 3]).toString());
    expect(File(p.join(root.path, recordPath)).existsSync(), isTrue);
    expect(File(p.join(root.path, releaseNotesPath)).existsSync(), isTrue);
    expect(events.last.type, DeployEventType.finished);
    expect(events.last.status, 'success');
  });

  test('a failed build skips the rest but still records the failure', () async {
    runner.exitCodes['flutter build'] = 1;
    final plan = planFor(DeployTarget.android, build: 46);
    final result = await executor().run(plan, plan.steps);

    expect(result.success, isFalse);
    expect(result.failedStep, 'build-android');
    final cmds = runner.joined;
    expect(cmds.any((c) => c.startsWith('firebase')), isFalse);
    expect(cmds.any((c) => c.startsWith('git tag')), isFalse);
    expect(cmds.any((c) => c.startsWith('git push')), isFalse);
    final record = result.record!;
    expect(record.status, 'failed');
    expect(record.failedStep, 'build-android');
    expect(record.error, 'exit code 1');
    final skipped = events
        .where((e) =>
            e.type == DeployEventType.stepFinished && e.status == 'skipped')
        .map((e) => e.stepId);
    expect(skipped, containsAll(['distribute', 'tag-deployment', 'push-tag']));
    expect(events.last.status, 'failed');
  });

  test('web: hosting config is isolated to one target and deployed with it',
      () async {
    fakeBuildOutputs();
    final plan = planFor(DeployTarget.web);
    final result = await executor().run(plan, plan.steps);
    expect(result.success, isTrue, reason: result.error);

    final cfg = jsonDecode(
        File(p.join(root.path, 'firebase.hosting-deploy-main.json'))
            .readAsStringSync()) as Map<String, Object?>;
    expect((cfg['hosting'] as List).length, 1);
    expect(((cfg['hosting'] as List).single as Map)['target'], 'main');
    expect(
        runner.joined.any((c) => c.startsWith(
            'firebase deploy --only hosting:main --config firebase.hosting-deploy-main.json')),
        isTrue);
    expect(result.record!.versionLabel, '1.2.3+202612070509.abcdef0');
  });

  test('the hosting URL is captured into the record', () async {
    fakeBuildOutputs();
    final plan = planFor(DeployTarget.web);
    final inner = runner;
    final r = _UrlRunner(inner);
    final e = Executor(
        root: root.path,
        git: FakeGit(),
        runner: r,
        emit: events.add,
        decryptScript: '/kit/decrypt.sh',
        clock: () => now);
    final result = await e.run(plan, plan.steps);
    expect(result.record!.url, 'https://my-app.web.app');
    expect(
        result.record!.toSummaryMarkdown(), contains('https://my-app.web.app'));
  });

  test('unknown hosting target fails the step with a clear message', () async {
    fakeBuildOutputs();
    final plan = planFor(DeployTarget.web);
    File(p.join(root.path, 'firebase.json')).writeAsStringSync(jsonEncode({
      'hosting': [
        {'target': 'other', 'public': 'x'}
      ]
    }));
    final result = await executor().run(plan, plan.steps);
    expect(result.failedStep, 'firebase-config');
    expect(result.error, contains('no hosting target "main"'));
  });

  test('an unresolved build number is refused before anything is built',
      () async {
    final plan = planFor(DeployTarget.android);
    final result = await executor().run(plan, plan.steps);
    expect(result.success, isFalse);
    expect(result.error, contains('build number is not resolved'));
    expect(runner.joined.any((c) => c.startsWith('flutter build')), isFalse);
  });

  test('release notes: override wins, and the notes land in the record',
      () async {
    fakeBuildOutputs();
    final plan = planFor(DeployTarget.android, build: 46);
    final result =
        await executor(notes: 'Hand-written notes').run(plan, plan.steps);
    expect(File(p.join(root.path, releaseNotesPath)).readAsStringSync().trim(),
        'Hand-written notes');
    expect(result.record!.releaseNotes, 'Hand-written notes');
  });

  test('CI: a summary is appended to GITHUB_STEP_SUMMARY', () async {
    fakeBuildOutputs();
    final summary = File(p.join(root.path, 'summary.md'));
    final plan = planFor(DeployTarget.android,
        build: 46,
        env: const BuildEnvironment(
            ci: true, runId: '55', runUrl: 'https://x/55'));
    final result =
        await executor(processEnv: {'GITHUB_STEP_SUMMARY': summary.path})
            .run(plan, plan.steps);
    expect(summary.readAsStringSync(),
        contains('Deploy success: android / prod 1.2.3+46'));
    expect(result.record!.ciRunUrl, 'https://x/55');
    expect(result.record!.buildSource, 'ci');
  });

  test('missing decrypt script is explained', () async {
    final plan = planFor(DeployTarget.android, build: 46);
    final e = Executor(
        root: root.path,
        git: FakeGit(),
        runner: runner,
        emit: events.add,
        decryptScript: null);
    final result = await e.run(plan, plan.steps);
    expect(result.failedStep, 'decrypt-secrets');
    expect(result.error, contains('ANYHOO_SOPS_DECRYPT'));
  });

  group('remote config', () {
    final baseline = jsonEncode({
      'parameters': {
        'welcome': {
          'defaultValue': {'value': 'hi'}
        }
      },
      'conditions': [],
    });
    FakeGit gitWithPreviousDeploy() => FakeGit({
          'tag --list deployed/remoteconfig/prod/*':
              'deployed/remoteconfig/prod/1.0.0+202611010000.aaaaaaa\n',
          'show deployed/remoteconfig/prod/1.0.0+202611010000.aaaaaaa:remoteconfig.template.json':
              baseline,
        });

    void liveTemplate(Map<String, Object?> live) {
      runner.onRun = (cmd, cwd) {
        if (cmd.contains('remoteconfig:get')) {
          File(cmd[cmd.indexOf('--output') + 1])
              .writeAsStringSync(jsonEncode(live));
        }
      };
    }

    test('first deploy: nothing to compare, publishes', () async {
      final plan = planFor(DeployTarget.remoteconfig);
      final result = await executor().run(plan, plan.steps);
      expect(result.success, isTrue, reason: result.error);
      expect(runner.joined.any((c) => c.contains('remoteconfig:get')), isFalse);
      expect(
          runner.joined.any((c) => c.startsWith(
              'firebase deploy --only remoteconfig --config firebase.remoteconfig-deploy-prod.json')),
          isTrue);
      final cfg = jsonDecode(
          File(p.join(root.path, 'firebase.remoteconfig-deploy-prod.json'))
              .readAsStringSync()) as Map<String, Object?>;
      expect(cfg, {
        'remoteconfig': {'template': 'remoteconfig.template.json'}
      });
    });

    test('live matches the last deploy: publishes', () async {
      liveTemplate(jsonDecode(baseline) as Map<String, Object?>);
      final plan = planFor(DeployTarget.remoteconfig);
      final result = await executor(fakeGit: gitWithPreviousDeploy())
          .run(plan, plan.steps);
      expect(result.success, isTrue, reason: result.error);
    });

    test('console edits since the last deploy block publishing', () async {
      liveTemplate({
        'parameters': {
          'welcome': {
            'defaultValue': {'value': 'hello from the console'}
          },
          'new_flag': {
            'defaultValue': {'value': 'true'}
          },
        },
        'conditions': [],
      });
      final plan = planFor(DeployTarget.remoteconfig);
      final result = await executor(fakeGit: gitWithPreviousDeploy())
          .run(plan, plan.steps);
      expect(result.success, isFalse);
      expect(result.failedStep, 'rc-drift');
      expect(result.error,
          contains('parameter "welcome" was changed in the console'));
      expect(result.error,
          contains('parameter "new_flag" was added in the console'));
      expect(
          runner.joined.any((c) => c.startsWith('firebase deploy')), isFalse);
      expect(result.record!.status, 'failed');
    });

    test('--force publishes anyway and records what was overwritten', () async {
      liveTemplate({'parameters': {}, 'conditions': []});
      final plan = planFor(DeployTarget.remoteconfig);
      final result =
          await executor(fakeGit: gitWithPreviousDeploy(), force: true)
              .run(plan, plan.steps);
      expect(result.success, isTrue, reason: result.error);
      expect(result.record!.warnings,
          contains(contains('Overwrote console changes')));
    });
  });

  group('GitHub Deployments', () {
    const env = {'GITHUB_REPOSITORY': 'acme/shop'};

    Map<String, Object?> readJson(String rel) =>
        jsonDecode(File(p.join(root.path, rel)).readAsStringSync())
            as Map<String, Object?>;

    test('a successful deploy creates a deployment and sets success', () async {
      fakeBuildOutputs();
      runner.output['deployments --input'] = ['42'];
      final plan = planFor(DeployTarget.web);
      final result = await executor(processEnv: env).run(plan, plan.steps);
      expect(result.success, isTrue, reason: result.error);

      final calls = runner.joined.where((c) => c.startsWith('gh api'));
      expect(calls.first, contains('repos/acme/shop/deployments --input'));
      expect(calls.last, contains('repos/acme/shop/deployments/42/statuses'));
      final created = readJson('.anyhoo/build/github-deployment.json');
      expect(created['ref'], git.commit);
      expect(created['environment'], 'prod-web');
      expect(created['production_environment'], isTrue);
      expect(created['required_contexts'], isEmpty);
      final status = readJson('.anyhoo/build/github-deployment-status.json');
      expect(status['state'], 'success');
      expect(result.record!.warnings, isEmpty);
    });

    test('a failed deploy is recorded as a failure deployment', () async {
      runner.exitCodes['flutter build'] = 1;
      runner.output['deployments --input'] = ['7'];
      final plan = planFor(DeployTarget.web);
      final result = await executor(processEnv: env).run(plan, plan.steps);
      expect(result.success, isFalse);
      final status = readJson('.anyhoo/build/github-deployment-status.json');
      expect(status['state'], 'failure');
      expect(status['description'], contains('build-web'));
      expect(status.containsKey('environment_url'), isFalse);
    });

    test('a problem with GitHub only warns; the deploy still succeeds',
        () async {
      fakeBuildOutputs();
      runner.exitCodes['gh api'] = 1;
      final plan = planFor(DeployTarget.web);
      final result = await executor(processEnv: env).run(plan, plan.steps);
      expect(result.success, isTrue);
      expect(result.record!.warnings.single,
          contains('GitHub Deployment not recorded'));
    });

    test('the repository comes from the origin remote outside CI', () async {
      fakeBuildOutputs();
      runner.output['deployments --input'] = ['9'];
      final plan = planFor(DeployTarget.web);
      final result = await executor(
              fakeGit: FakeGit(
                  {'remote get-url origin': 'git@github.com:acme/shop.git\n'}))
          .run(plan, plan.steps);
      expect(result.success, isTrue);
      expect(runner.joined.any((c) => c.contains('repos/acme/shop/')), isTrue);
    });

    test('no GitHub remote: warns and calls nothing', () async {
      fakeBuildOutputs();
      final plan = planFor(DeployTarget.web);
      final result = await executor().run(plan, plan.steps);
      expect(result.success, isTrue);
      expect(runner.joined.where((c) => c.startsWith('gh ')), isEmpty);
      expect(result.record!.warnings.single, contains('repository'));
    });

    test('can be turned off in the config', () {
      final off = DeployConfig.parse(File('example/deploy.yaml')
          .readAsStringSync()
          .replaceFirst('schema_version: 1',
              'schema_version: 1\ngithub_deployments: false'));
      final plan = buildPlan(
          off,
          DeployRequest(
              target: DeployTarget.web,
              flavor: off.flavor('prod'),
              version: AppVersion.parse('1.2.3'),
              git: git,
              now: now));
      expect(plan.steps.any((s) => s.id == 'github-deployment'), isFalse);
    });
  });

  group('backend stamp file', () {
    const stampPath = 'functions/lib/deployed_version.g.dart';

    DeployPlan backendPlan() {
      final withStamp = DeployConfig.parse(File('example/deploy.yaml')
          .readAsStringSync()
          .replaceFirst('  experiments: []',
              '  experiments: []\n  stamp_file: $stampPath'));
      return buildPlan(
        withStamp,
        DeployRequest(
          target: DeployTarget.backend,
          flavor: withStamp.flavor('prod'),
          version: AppVersion.parse('1.2.3'),
          git: git,
          now: now,
        ),
      );
    }

    test('is written right before the deploy and restored right after', () {
      final ids = [for (final s in backendPlan().steps) s.id];
      expect(ids.indexOf('stamp-backend'), ids.indexOf('deploy-backend') - 1);
      expect(ids.indexOf('unstamp-backend'), ids.indexOf('deploy-backend') + 1);
    });

    test('the file holds the stamp, and git restores it afterwards', () async {
      File(p.join(root.path, stampPath))
        ..createSync(recursive: true)
        ..writeAsStringSync('const Map<String, String> deployedVersion = {};');
      final plan = backendPlan();
      String? during;
      runner.onRun = (cmd, cwd) {
        if (cmd.first == 'firebase' && cmd[1] == 'deploy') {
          during = File(p.join(root.path, stampPath)).readAsStringSync();
        }
      };
      final result = await executor().run(plan, plan.steps);
      expect(result.success, isTrue, reason: result.error);
      expect(during, contains("'APP_VERSION': '1.2.3'"));
      expect(during, contains("'APP_COMMIT_SHORT': 'abcdef0'"));
      expect(runner.joined, contains('git checkout -- $stampPath'));
    });

    test('is restored even when the deploy fails', () async {
      runner.exitCodes['firebase deploy'] = 1;
      final plan = backendPlan();
      final result = await executor().run(plan, plan.steps);
      expect(result.success, isFalse);
      expect(runner.joined, contains('git checkout -- $stampPath'));
    });

    test('values are escaped into valid Dart strings', () {
      // ignore: prefer_single_quotes
      final text = renderStampFile({'A': r"it's a $x\y"});
      expect(text, contains(r"'A': 'it\'s a \$x\\y',"));
    });
  });
}

/// Wraps [FakeRunner] and prints what `firebase deploy` prints for hosting.
class _UrlRunner implements ProcessRunner {
  _UrlRunner(this.inner);
  final FakeRunner inner;
  @override
  Future<int> run(List<String> command,
      {required String workingDirectory,
      Map<String, String> environment = const {},
      void Function(String line)? onLine}) async {
    final code = await inner.run(command,
        workingDirectory: workingDirectory,
        environment: environment,
        onLine: onLine);
    if (command.first == 'firebase' && command[1] == 'deploy') {
      onLine?.call('Hosting URL: https://my-app.web.app');
    }
    return code;
  }
}
