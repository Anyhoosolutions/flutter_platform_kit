import 'dart:io';

import 'package:anyhoo_deploy/anyhoo_deploy.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

void main() {
  group('prepareDeployCheckout against a real repository', () {
    late Directory base;
    late String repo;
    late String wtDir;
    late ProcessGitClient git;

    Future<String> g(List<String> args, [String? cwd]) => ProcessGitClient(workingDirectory: cwd ?? repo).run(args);
    Future<String> commit(String file, String text) async {
      File(p.join(repo, file)).writeAsStringSync(text);
      await g(['add', '-A']);
      await g(['commit', '-q', '-m', 'edit $file']);
      return (await g(['rev-parse', 'HEAD'])).trim();
    }

    Future<DeployCheckout> prepare({String? ref, bool create = true}) => prepareDeployCheckout(
      root: repo,
      git: git,
      gitIn: (d) => ProcessGitClient(workingDirectory: d),
      ref: ref,
      worktreeDir: wtDir,
      create: create,
    );

    setUp(() async {
      base = Directory.systemTemp.createTempSync('anyhoo_checkout_test');
      final real = base.resolveSymbolicLinksSync();
      repo = p.join(real, 'myapp');
      wtDir = p.join(real, '.anyhoo-worktrees', 'myapp');
      Directory(repo).createSync();
      git = ProcessGitClient(workingDirectory: repo);
      await g(['init', '-q', '-b', 'main']);
      await g(['config', 'user.email', 't@example.com']);
      await g(['config', 'user.name', 'T']);
      await g(['config', 'commit.gpgsign', 'false']);
    });
    tearDown(() => base.deleteSync(recursive: true));

    test('checks out HEAD in a new worktree and leaves the repo alone', () async {
      final first = await commit('a.txt', 'one');
      File(p.join(repo, 'a.txt')).writeAsStringSync('dirty');
      final c = await prepare();

      expect(c.worktree, isTrue);
      expect(c.root, wtDir);
      expect(c.commit, first);
      expect(c.mainRepo, repo);
      // The commit is deployed, not the uncommitted edit.
      expect(File(p.join(wtDir, 'a.txt')).readAsStringSync(), 'one');
      expect(File(p.join(repo, 'a.txt')).readAsStringSync(), 'dirty');
      expect(c.warnings.single, contains('Uncommitted changes'));
    });

    test('--commit picks a commit; a branch tip includes its stack', () async {
      await commit('a.txt', 'base');
      await g(['checkout', '-q', '-b', 'stack-1']);
      await commit('b.txt', 'one');
      await g(['checkout', '-q', '-b', 'stack-2']);
      final tip = await commit('c.txt', 'two');
      await g(['checkout', '-q', '-b', 'unrelated', 'main']);
      await commit('d.txt', 'other');

      final c = await prepare(ref: 'stack-2');
      expect(c.commit, tip);
      expect(File(p.join(wtDir, 'b.txt')).existsSync(), isTrue, reason: 'stacked parent is included');
      expect(File(p.join(wtDir, 'c.txt')).existsSync(), isTrue);
      expect(File(p.join(wtDir, 'd.txt')).existsSync(), isFalse, reason: 'unrelated branch is not');
    });

    test('starts from a fresh worktree each time, dropping ignored and stray files', () async {
      File(p.join(repo, '.gitignore')).writeAsStringSync('cache/\n');
      final first = await commit('a.txt', 'one');
      await prepare();
      Directory(p.join(wtDir, 'cache')).createSync();
      File(p.join(wtDir, 'cache', 'x')).writeAsStringSync('stale');
      File(p.join(wtDir, 'stray.txt')).writeAsStringSync('drop');
      File(p.join(wtDir, 'a.txt')).writeAsStringSync('edited');

      final second = await commit('a.txt', 'two');
      final c = await prepare();

      expect(c.commit, second);
      expect(second, isNot(first));
      expect(File(p.join(wtDir, 'a.txt')).readAsStringSync(), 'two');
      expect(File(p.join(wtDir, 'cache', 'x')).existsSync(), isFalse);
      expect(File(p.join(wtDir, 'stray.txt')).existsSync(), isFalse);
    });

    test('removeDeployCheckout deletes the worktree and unregisters it', () async {
      await commit('a.txt', 'one');
      final c = await prepare();
      expect(c.worktreeDir, wtDir);
      await removeDeployCheckout(git: git, dir: wtDir);
      expect(Directory(wtDir).existsSync(), isFalse);
      expect(await g(['worktree', 'list', '--porcelain']), isNot(contains(wtDir)));
      // Removing it again is harmless.
      await removeDeployCheckout(git: git, dir: wtDir);
    });

    test('refuses the GitButler workspace without --commit', () async {
      await commit('a.txt', 'one');
      await g(['checkout', '-q', '-b', 'gitbutler/workspace']);
      await expectLater(
        prepare(),
        throwsA(isA<DeployCheckoutException>().having((e) => e.message, 'message', contains('--commit'))),
      );
      // An explicit commit still works from there.
      final c = await prepare(ref: 'main');
      expect(c.worktree, isTrue);
    });

    test('rejects unknown refs and a folder that is not a worktree', () async {
      await commit('a.txt', 'one');
      await expectLater(prepare(ref: 'nope'), throwsA(isA<DeployCheckoutException>()));
      Directory(wtDir).createSync(recursive: true);
      await expectLater(prepare(), throwsA(isA<DeployCheckoutException>()));
    });

    test('create: false needs an existing worktree and does not move it', () async {
      final first = await commit('a.txt', 'one');
      await expectLater(prepare(create: false), throwsA(isA<DeployCheckoutException>()));
      await prepare();
      await commit('a.txt', 'two');
      final c = await prepare(create: false);
      expect(c.commit, first);
      expect(c.root, wtDir);
    });

    test('describing a deploy creates nothing and says where it will run', () async {
      final first = await commit('a.txt', 'one');
      final d = await describeDeployCheckout(
        root: repo,
        git: git,
        gitIn: (d) => ProcessGitClient(workingDirectory: d),
        worktreeDir: wtDir,
      );
      expect(Directory(wtDir).existsSync(), isFalse);
      expect(d.worktree, isTrue);
      expect(d.root, wtDir);
      expect(d.commit, first);
      expect(d.exists, isFalse);
      expect(d.describe(), contains(wtDir));
      expect(d.describe(), contains('created on first use'));
      expect(d.toJson(), containsPair('mode', 'worktree'));

      await prepare();
      final after = await describeDeployCheckout(
        root: repo,
        git: git,
        gitIn: (d) => ProcessGitClient(workingDirectory: d),
        worktreeDir: wtDir,
      );
      expect(after.exists, isTrue);
      expect(after.describe(), isNot(contains('created on first use')));
    });

    test('describing under GitButler explains that --commit is needed', () async {
      await commit('a.txt', 'one');
      await g(['checkout', '-q', '-b', 'gitbutler/workspace']);
      final d = await describeDeployCheckout(
        root: repo,
        git: git,
        gitIn: (d) => ProcessGitClient(workingDirectory: d),
        worktreeDir: wtDir,
      );
      expect(d.commit, isNull);
      expect(d.note, contains('--commit'));
      expect(Directory(wtDir).existsSync(), isFalse);
    });

    test('describing `deploy` reports the commit the worktree has', () async {
      final first = await commit('a.txt', 'one');
      await prepare();
      await commit('a.txt', 'two');
      final d = await describeDeployCheckout(
        root: repo,
        git: git,
        gitIn: (d) => ProcessGitClient(workingDirectory: d),
        worktreeDir: wtDir,
        useExisting: true,
      );
      expect(d.commit, first);
    });

    test('in place is described as the current directory', () {
      const d = DeployCheckoutPlan.inPlace('/repo');
      expect(d.describe(), contains('/repo'));
      expect(d.toJson(), {'mode': 'in-place', 'root': '/repo'});
    });

    test('running inside the deploy worktree changes nothing', () async {
      final first = await commit('a.txt', 'one');
      await prepare();
      final c = await prepareDeployCheckout(
        root: wtDir,
        git: ProcessGitClient(workingDirectory: wtDir),
        gitIn: (d) => ProcessGitClient(workingDirectory: d),
        worktreeDir: wtDir,
      );
      expect(c.root, wtDir);
      expect(c.commit, first);
      expect(c.mainRepo, repo);
      expect(c.worktreeDir, isNull);
    });
  });

  group('resolveAgeKey', () {
    late Directory base;
    late String main;
    late String wt;
    late String home;

    File touch(String path) => File(path)
      ..createSync(recursive: true)
      ..writeAsStringSync('AGE-SECRET-KEY-TEST');

    AgeKeyResolution resolve({Map<String, String> env = const {}, String? configured}) =>
        resolveAgeKey(root: wt, mainRepo: main, project: 'myapp', environment: env, configured: configured, home: home);

    setUp(() {
      base = Directory.systemTemp.createTempSync('anyhoo_agekey_test');
      main = p.join(base.path, 'myapp');
      wt = p.join(base.path, 'wt');
      Directory(main).createSync();
      Directory(wt).createSync();
      home = p.join(base.path, 'home');
    });
    tearDown(() => base.deleteSync(recursive: true));

    test('nothing found lists where it looked', () {
      final r = resolve();
      expect(r.found, isFalse);
      expect(r.searched, contains(p.join(home, '.config', 'anyhoo', 'myapp-age-key.txt')));
      expect(r.searched, contains(p.join(main, 'age-key.txt')));
    });

    test('a key in the checkout is left to the decrypt script', () {
      touch(p.join(wt, 'age-key.txt'));
      final r = resolve();
      expect(r.provided, isTrue);
      expect(r.keyFile, isNull);
    });

    test('the environment wins over files', () {
      touch(p.join(main, 'age-key.txt'));
      expect(resolve(env: {'SOPS_AGE_KEY': 'x'}).provided, isTrue);
      expect(resolve(env: {'SOPS_AGE_KEY_FILE': '/k'}).provided, isTrue);
    });

    test('config path, then main checkout, then the project-named file', () {
      final named = touch(p.join(home, '.config', 'anyhoo', 'myapp-age-key.txt'));
      expect(resolve().keyFile, named.path);

      final inMain = touch(p.join(main, 'age-key.txt'));
      expect(resolve().keyFile, inMain.path);

      final configured = touch(p.join(base.path, 'keys', 'mine.txt'));
      expect(resolve(configured: configured.path).keyFile, configured.path);
    });

    test('config path expands ~ and is relative to the main checkout', () {
      final inHome = touch(p.join(home, 'keys', 'a.txt'));
      expect(resolve(configured: '~/keys/a.txt').keyFile, inHome.path);
      final rel = touch(p.join(main, 'secrets-key.txt'));
      expect(resolve(configured: 'secrets-key.txt').keyFile, rel.path);
    });

    test('another project\'s key is never picked up', () {
      touch(p.join(home, '.config', 'anyhoo', 'otherapp-age-key.txt'));
      expect(resolve().found, isFalse);
    });
  });
}
