import 'package:anyhoo_deploy/anyhoo_deploy.dart';
import 'package:test/test.dart';

void main() {
  final config = DeployConfig.load('example/deploy.yaml');
  const git = GitInfo(
      commit: 'abcdef0123456789abcdef0123456789abcdef01',
      branch: 'main',
      dirty: false);
  final now = DateTime.utc(2026, 12, 7, 5, 9);

  DeployPlan plan(DeployTarget t,
          {String flavor = 'prod', BuildNumber? build, GitInfo g = git}) =>
      buildPlan(
        config,
        DeployRequest(
          target: t,
          flavor: config.flavor(flavor),
          version: AppVersion.parse('1.2.3+95'),
          buildNumber: build,
          git: g,
          now: now,
        ),
      );

  PlanStep step(DeployPlan p, String id) =>
      p.steps.firstWhere((s) => s.id == id);

  test('android: build stamps version via dart-define, never rewrites files',
      () {
    final p = plan(DeployTarget.android,
        build: const BuildNumber(121, BuildNumberSource.appDistribution));
    final build = step(p, 'build-android');
    expect(build.workingDirectory, 'apps/app');
    expect(build.command,
        containsAllInOrder(['flutter', 'build', 'apk', '--release']));
    expect(build.command, containsAllInOrder(['--flavor', 'prod']));
    expect(build.command,
        containsAllInOrder(['--build-name', '1.2.3', '--build-number', '121']));
    expect(build.command, contains('--dart-define=APP_VERSION=1.2.3'));
    expect(build.command, contains('--dart-define=APP_BUILD_NUMBER=121'));
    expect(build.command, contains('--dart-define=APP_COMMIT=${git.commit}'));
    expect(build.command, contains('--dart-define-from-file=config/prod.json'));
    expect(
        build.produces, 'build/app/outputs/flutter-apk/app-prod-release.apk');
  });

  test('android: distribute uses the artifact token and a notes file', () {
    final d = step(plan(DeployTarget.android), 'distribute');
    expect(d.command, contains(artifactToken));
    expect(d.command, containsAllInOrder(['--groups', 'testers']));
    expect(d.command,
        containsAllInOrder(['--release-notes-file', releaseNotesPath]));
    expect(d.environment['GOOGLE_APPLICATION_CREDENTIALS'],
        'firebase_service_account.json');
  });

  test('unresolved build number is shown as a placeholder', () {
    final p = plan(DeployTarget.ios);
    expect(p.request.versionLabel, '1.2.3+<build number>');
    expect(step(p, 'build-ios').command, contains('<build number>'));
  });

  test('web is identified by date + commit and gets no build number', () {
    final p = plan(DeployTarget.web);
    expect(p.request.versionLabel, '1.2.3+202612070509.abcdef0');
    expect(step(p, 'build-web').command!.join(' '),
        isNot(contains('--build-number')));
    expect(step(p, 'tag-deployment').command,
        contains('deployed/web/prod/1.2.3+202612070509.abcdef0'));
    expect(
        step(p, 'deploy-hosting').command,
        containsAllInOrder(
            ['--only', 'hosting:main', '--project', 'my-app-prod']));
  });

  test('backend runs the functions build before deploying', () {
    final p = plan(DeployTarget.backend);
    final ids = p.steps.map((s) => s.id).toList();
    expect(ids.indexOf('functions-install'),
        lessThan(ids.indexOf('functions-build')));
    expect(ids.indexOf('functions-build'),
        lessThan(ids.indexOf('deploy-backend')));
    expect(step(p, 'deploy-backend').command,
        containsAllInOrder(['--only', 'functions,firestore,storage']));
  });

  test('every plan ends by recording, and recording also runs on failure', () {
    for (final t in DeployTarget.values) {
      final p = plan(t);
      expect(p.steps.last.id, 'record-deployment');
      expect(p.steps.last.runsOnFailure, isTrue);
    }
  });

  test('phases can be run separately', () {
    final p = plan(DeployTarget.android);
    expect(p.only({PlanPhase.build}).steps.map((s) => s.id), ['build-android']);
    expect(p.phase(PlanPhase.deploy).map((s) => s.id),
        ['release-notes', 'distribute']);
  });

  test('flavor without the target is refused', () {
    expect(
        () => plan(DeployTarget.ios, flavor: 'staging'), throwsArgumentError);
  });

  test('render flags a dirty tree and warnings; json carries the tool version',
      () {
    final p = plan(DeployTarget.android,
        g: const GitInfo(commit: 'abcdef0123', branch: 'x', dirty: true),
        build: const BuildNumber(7, BuildNumberSource.fallback,
            warning: 'careful'));
    final text = p.render();
    expect(text, contains('uncommitted changes'));
    expect(text, contains('Warning:  careful'));
    expect(text, contains('dry run'));
    expect(p.toJson()['toolVersion'], anyhooDeployVersion);
    expect(p.toJson()['dirty'], isTrue);
  });

  test('hosting deploys use an isolated one-target config', () {
    final p = plan(DeployTarget.web);
    final cfg = step(p, 'firebase-config');
    expect(cfg.internal, InternalAction.firebaseConfig);
    expect(cfg.data, containsPair('kind', 'hosting'));
    expect(cfg.data, containsPair('path', 'firebase.hosting-deploy-main.json'));
    final ids = p.steps.map((s) => s.id).toList();
    expect(ids.indexOf('firebase-config'),
        lessThan(ids.indexOf('deploy-hosting')));
  });

  test('remote config: drift check, isolated config, publish', () {
    final p = plan(DeployTarget.remoteconfig, flavor: 'staging');
    final ids = p.steps.map((s) => s.id).toList();
    expect(
        ids,
        containsAllInOrder([
          'rc-drift',
          'firebase-config',
          'deploy-remoteconfig',
          'tag-deployment'
        ]));
    expect(step(p, 'firebase-config').data,
        containsPair('template', 'remoteconfig.staging.json'));
    expect(
        step(p, 'deploy-remoteconfig').command,
        containsAllInOrder([
          'firebase',
          'deploy',
          '--only',
          'remoteconfig',
          '--config',
          'firebase.remoteconfig-deploy-staging.json',
          '--project',
          'my-app-staging',
        ]));
    expect(p.request.versionLabel, startsWith('1.2.3+202612070509.'));
  });

  test('decrypt uses the shared script, tagged for the platform', () {
    for (final (t, tag) in [
      (DeployTarget.android, 'android'),
      (DeployTarget.web, 'web'),
      (DeployTarget.backend, 'backend'),
      (DeployTarget.remoteconfig, 'backend'),
    ]) {
      final d = step(plan(t), 'decrypt-secrets');
      expect(d.command!.first, decryptScriptToken);
      expect(d.command, containsAllInOrder(['--tags', tag]));
      expect(d.command,
          containsAllInOrder(['--config', 'scripts/secrets-config.txt']));
      expect(d.phase, PlanPhase.prepare);
    }
  });

  test('build is stamped with debugging context', () {
    final p = buildPlan(
      config,
      DeployRequest(
        target: DeployTarget.android,
        flavor: config.flavor('prod'),
        version: AppVersion.parse('1.2.3'),
        buildNumber: const BuildNumber(46, BuildNumberSource.explicit),
        git: const GitInfo(
            commit: 'abcdef0123456789', branch: 'main', dirty: true),
        now: now,
        environment: const BuildEnvironment(ci: true, runId: '987'),
      ),
    );
    final c = step(p, 'build-android').command!;
    expect(c, contains('--dart-define=APP_FLAVOR=prod'));
    expect(c, contains('--dart-define=APP_FIREBASE_PROJECT=my-app-prod'));
    expect(c, contains('--dart-define=APP_DIRTY=true'));
    expect(c, contains('--dart-define=APP_BUILD_SOURCE=ci'));
    expect(c, contains('--dart-define=APP_CI_RUN_ID=987'));
    expect(
        c,
        contains(
            '--dart-define=APP_RELEASE_ID=deployed/android/prod/1.2.3+46'));
    expect(c, contains('--dart-define=APP_TOOL_VERSION=$anyhooDeployVersion'));
    expect(c.join(' '), isNot(contains('github.com')));
  });

  test('the deploy tag points at the built commit, not whatever HEAD is', () {
    final t = step(plan(DeployTarget.web), 'tag-deployment').command!;
    expect(t.sublist(0, 4),
        ['git', 'tag', '-a', 'deployed/web/prod/1.2.3+202612070509.abcdef0']);
    expect(t[4], git.commit);
  });

  test('local builds are labelled local, with no run id', () {
    final c = step(plan(DeployTarget.web), 'build-web').command!;
    expect(c, contains('--dart-define=APP_BUILD_SOURCE=local'));
    expect(
        c.where((a) => a.startsWith('--dart-define=APP_CI_RUN_ID')), isEmpty);
  });

  test('shellQuote protects arguments for display', () {
    expect(shellQuote('plain'), 'plain');
    expect(shellQuote('has space'), "'has space'");
    expect(shellQuote("it's"), r"'it'\''s'");
  });
}
