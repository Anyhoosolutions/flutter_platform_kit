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

  test('testflight: exports with the plist, uploads with altool', () {
    final p = plan(DeployTarget.testflight,
        build: const BuildNumber(7, BuildNumberSource.explicit));
    final build = step(p, 'build-testflight');
    expect(build.command,
        containsAllInOrder(['flutter', 'build', 'ipa', '--release']));
    expect(build.command, containsAllInOrder(['--flavor', 'prod']));
    expect(
        build.command,
        containsAllInOrder([
          '--export-options-plist',
          'ios/export_options/export_options_prod_appstore.plist',
          '--build-number',
          '7'
        ]));
    expect(build.command, isNot(contains('--export-method')));
    expect(build.environment, {'SIGNING_PROFILE_KIND': 'appstore'});
    expect(build.produces, 'build/ios/ipa/*.ipa');
    final upload = step(p, 'upload-testflight');
    expect(upload.phase, PlanPhase.deploy);
    expect(upload.command, contains(artifactToken));
    expect(upload.command!.join(' '), contains('altool'));
    expect(p.request.versionLabel, '1.2.3+7');
  });

  test('macosTestflight: archives, checks symbols, exports a pkg, uploads', () {
    final p = plan(DeployTarget.macosTestflight,
        build: const BuildNumber(7, BuildNumberSource.explicit));
    expect(p.request.versionLabel, '1.2.3+7');
    final build = step(p, 'build-macos');
    expect(build.workingDirectory, 'apps/app');
    expect(
        build.command,
        containsAllInOrder(
            ['flutter', 'build', 'macos', '--release', '--flavor', 'prod']));
    expect(build.command, containsAllInOrder(['--build-number', '7']));

    final archive = step(p, 'archive-macos');
    expect(archive.phase, PlanPhase.build);
    expect(
        archive.command,
        containsAllInOrder([
          'xcodebuild',
          'archive',
          '-workspace',
          'macos/Runner.xcworkspace',
          '-scheme',
          'prod',
          '-configuration',
          'Release',
          '-archivePath',
          'build/macos-appstore/prod.xcarchive',
        ]));
    expect(archive.command, contains('FLUTTER_BUILD_NUMBER=7'));

    final verify = step(p, 'verify-macos-symbols');
    expect(verify.command!.join(' '), contains('nm -gUj'));
    expect(
        verify.command,
        containsAllInOrder([
          'build/macos/Build/Products/Release-prod/*.app',
          'build/macos-appstore/prod.xcarchive/Products/Applications/*.app',
        ]));

    final export = step(p, 'export-macos');
    expect(
        export.command,
        containsAllInOrder([
          'xcodebuild',
          '-exportArchive',
          '-exportOptionsPlist',
          'macos/export_options/export_options_prod_appstore.plist',
        ]));
    expect(export.produces, 'build/macos-appstore/export/*.pkg');

    // Build steps run in order, symbols checked before anything is exported.
    final ids = [for (final s in p.steps) s.id];
    expect(ids.indexOf('archive-macos'),
        lessThan(ids.indexOf('verify-macos-symbols')));
    expect(ids.indexOf('verify-macos-symbols'),
        lessThan(ids.indexOf('export-macos')));

    final upload = step(p, 'upload-macos-testflight');
    expect(upload.phase, PlanPhase.deploy);
    expect(upload.command, contains(artifactToken));
    expect(upload.command!.join(' '), contains('--upload-package'));
    expect(upload.command!.join(' '), contains('--type macos'));
  });

  test('macos: builds the .app and installs it, with no build number', () {
    final p = plan(DeployTarget.macos);
    expect(p.request.versionLabel, '1.2.3+202612070509.abcdef0');
    final build = step(p, 'build-macos');
    expect(build.workingDirectory, 'apps/app');
    expect(build.command,
        containsAllInOrder(['flutter', 'build', 'macos', '--release']));
    expect(build.command, isNot(contains('--flavor')));
    expect(build.command, isNot(contains('--build-number')));
    expect(build.command, contains('--dart-define-from-file=config/prod.json'));
    expect(build.produces, 'build/macos/Build/Products/Release/*.app');
    final install = step(p, 'install-macos');
    expect(install.phase, PlanPhase.deploy);
    expect(
        install.command, containsAllInOrder([artifactToken, '/Applications']));
  });

  test('macos flavor builds from its own products directory', () {
    final c = DeployConfig.parse('''
schema_version: 1
flavors:
  staging:
    target_file: lib/main.dart
    firebase_project_id: p
    macos:
      flavor: staging
      install_dir: /tmp/apps
''');
    final p = buildPlan(
        c,
        DeployRequest(
          target: DeployTarget.macos,
          flavor: c.flavor('staging'),
          version: AppVersion.parse('1.2.3'),
          git: git,
          now: now,
        ));
    final build = step(p, 'build-macos');
    expect(build.command, containsAllInOrder(['--flavor', 'staging']));
    expect(build.produces, 'build/macos/Build/Products/Release-staging/*.app');
    expect(step(p, 'install-macos').command, contains('/tmp/apps'));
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
    expect(ids.indexOf('functions-install-functions'),
        lessThan(ids.indexOf('functions-build-functions')));
    expect(ids.indexOf('functions-build-functions'),
        lessThan(ids.indexOf('deploy-backend')));
    expect(step(p, 'deploy-backend').command,
        containsAllInOrder(['--only', 'functions,firestore,storage']));
  });

  test('every plan ends by recording, and recording also runs on failure', () {
    for (final t in DeployTarget.values) {
      final p = plan(t);
      final ids = [for (final s in p.steps) s.id];
      expect(ids.sublist(ids.length - 2),
          ['record-deployment', 'github-deployment']);
      expect(p.steps.last.runsOnFailure, isTrue);
      expect(step(p, 'record-deployment').runsOnFailure, isTrue);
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

  test('render and json say where the deploy will run', () {
    final base = plan(DeployTarget.web);
    expect(base.render(), isNot(contains('Deploys:')));
    expect(base.toJson(), isNot(contains('deployFrom')));

    final inWorktree = base.withCheckout(const DeployCheckoutPlan.worktree(
        root: '/w/.anyhoo-worktrees/app',
        commit: 'abcdef0123456',
        exists: false));
    expect(
        inWorktree.render(),
        contains('Deploys:  worktree /w/.anyhoo-worktrees/app at commit '
            'abcdef0 (created on first use)'));
    expect(inWorktree.toJson()['deployFrom'], {
      'mode': 'worktree',
      'root': '/w/.anyhoo-worktrees/app',
      'commit': 'abcdef0123456',
      'exists': false,
    });
    // Survives `only`, which `build` and `deploy` use.
    expect(inWorktree.only({PlanPhase.build}).toJson(), contains('deployFrom'));

    final needsCommit = base.withCheckout(const DeployCheckoutPlan.worktree(
        root: '/w', commit: null, exists: false, note: 'pass --commit'));
    expect(needsCommit.render(), contains('Note:     pass --commit'));

    final inPlace =
        base.withCheckout(const DeployCheckoutPlan.inPlace('/repo'));
    expect(inPlace.render(), contains('Deploys:  the current directory'));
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

  group('3a additions', () {
    DeployConfig cfg(String yaml) => DeployConfig.parse(yaml);
    DeployPlan planWith(DeployConfig c, DeployTarget t, {bool force = false}) =>
        buildPlan(
          c,
          DeployRequest(
            target: t,
            flavor: c.flavor(null),
            version: AppVersion.parse('1.0.0'),
            git: git,
            now: now,
            firebaseForce: force,
          ),
        );

    const base = '''
schema_version: 1
flutter: {version: "3.47.9", pub_get: true}
before_build: [scripts/stamp.sh, "echo two"]
secrets: {decrypt: false}
flavors:
  prod:
    target_file: lib/main.dart
    firebase_project_id: p
    web: {hosting_target: main}
backend:
  experiments: [dartfunctions]
  functions:
    - {path: functions-triggers, install: "npm ci && chmod +x x"}
    - {path: other}
''';

    test('pub get and before_build hooks run in prepare, in order', () {
      final p = planWith(cfg(base), DeployTarget.web);
      final ids = p.steps.map((s) => s.id).toList();
      expect(ids.sublist(0, 4),
          ['pub-get', 'before-build-1', 'before-build-2', 'resolve-version']);
      expect(p.steps[0].command, ['flutter', 'pub', 'get']);
      expect(p.steps[0].workingDirectory, '.');
      expect(p.steps[1].command, ['sh', '-c', 'scripts/stamp.sh']);
      expect(p.steps[0].phase, PlanPhase.prepare);
    });

    test('hooks do not run for targets that do not build Flutter', () {
      final ids = planWith(cfg(base), DeployTarget.backend)
          .steps
          .map((s) => s.id)
          .toList();
      expect(ids, contains('pub-get'));
      expect(ids.any((i) => i.startsWith('before-build')), isFalse);
    });

    test('pub get can be turned off; remote config never needs it', () {
      final off = cfg(base.replaceFirst('pub_get: true', 'pub_get: false'));
      expect(planWith(off, DeployTarget.web).steps.map((s) => s.id),
          isNot(contains('pub-get')));
      expect(
          planWith(
                  cfg('${base}remoteconfig_note: x'
                      .replaceFirst('remoteconfig_note: x', '')
                      .replaceFirst('    web: {hosting_target: main}',
                          '    web: {hosting_target: main}\n    remoteconfig:')),
                  DeployTarget.remoteconfig)
              .steps
              .map((s) => s.id),
          isNot(contains('pub-get')));
    });

    test('backend: per-codebase install/build, experiments before deploy', () {
      final p = planWith(cfg(base), DeployTarget.backend);
      final ids = p.steps.map((s) => s.id).toList();
      final install = step(p, 'functions-install-functions-triggers');
      expect(install.workingDirectory, 'functions-triggers');
      expect(install.command, ['sh', '-c', 'npm ci && chmod +x x']);
      expect(ids.any((i) => i.contains('other')), isFalse,
          reason: 'a codebase with nothing to install or build adds no step');
      expect(step(p, 'experiment-dartfunctions').command,
          ['firebase', 'experiments:enable', 'dartfunctions']);
      expect(ids.indexOf('experiment-dartfunctions'),
          lessThan(ids.indexOf('deploy-backend')));
      expect(step(p, 'experiment-dartfunctions').phase, PlanPhase.deploy);
    });

    test('--firebase-force reaches the backend deploy only when asked', () {
      expect(
          step(planWith(cfg(base), DeployTarget.backend), 'deploy-backend')
              .command,
          isNot(contains('--force')));
      expect(
          step(planWith(cfg(base), DeployTarget.backend, force: true),
                  'deploy-backend')
              .command,
          contains('--force'));
    });

    test('render swaps tokens for display', () {
      final p = plan(DeployTarget.web);
      expect(p.render(), contains(decryptScriptToken));
      expect(p.render(tokens: {decryptScriptToken: '/kit/decrypt.sh'}),
          contains('/kit/decrypt.sh --tags web'));
    });
  });

  test('shellQuote protects arguments for display', () {
    expect(shellQuote('plain'), 'plain');
    expect(shellQuote('has space'), "'has space'");
    expect(shellQuote("it's"), r"'it'\''s'");
  });
}
