import 'dart:io';

import 'package:anyhoo_deploy/anyhoo_deploy.dart';
import 'package:test/test.dart';

void main() {
  group('parseLog', () {
    String rec(String sha, String parents, String subject,
            [String body = '']) =>
        '$sha\x1f$parents\x1f$subject\x1f$body\x1e';

    test('squash merge: PR number moves out of the title', () {
      final e =
          parseLog(rec('a1', 'p1', 'Add guest welcome screen (#177)')).single;
      expect(e.title, 'Add guest welcome screen');
      expect(e.pullRequest, 177);
      expect(e.line, 'Add guest welcome screen (#177)');
    });

    test('merge commit: uses the PR title from the body', () {
      final e = parseLog(rec('b1', 'p1 p2', 'Merge pull request #12 from x/y',
              '\nFix login crash\n'))
          .single;
      expect(e.title, 'Fix login crash');
      expect(e.pullRequest, 12);
    });

    test('plain commit has no PR', () {
      final e = parseLog(rec('c1', 'p1', 'Tweak colours')).single;
      expect(e.pullRequest, isNull);
      expect(e.line, 'Tweak colours');
    });
  });

  group('toMarkdown', () {
    ReleaseNotes notes(int n) => ReleaseNotes(entries: [
          for (var i = 0; i < n; i++)
            ReleaseNoteEntry(commit: 'c$i', title: 'Change number $i'),
        ]);

    test('empty', () {
      expect(const ReleaseNotes(entries: []).toMarkdown(),
          'No changes since the last deploy.');
    });
    test('truncates at a line boundary and says how many were cut', () {
      final md = notes(10).toMarkdown(maxChars: 80);
      expect(md.length, lessThanOrEqualTo(80));
      expect(md.split('\n').last, matches(RegExp(r'^- …and \d+ more$')));
      expect(md, startsWith('- Change number 0'));
    });
    test('no truncation when it fits', () {
      expect(notes(2).toMarkdown(maxChars: 1000),
          '- Change number 0\n- Change number 1');
    });
  });

  group('generateReleaseNotes against a real repository', () {
    late Directory dir;
    late ProcessGitClient git;

    Future<void> g(List<String> args) => git.run(args);
    Future<void> commit(String subject) =>
        g(['commit', '--allow-empty', '-q', '-m', subject]);

    setUp(() async {
      dir = Directory.systemTemp.createTempSync('anyhoo_deploy_test');
      git = ProcessGitClient(workingDirectory: dir.path);
      await g(['init', '-q', '-b', 'main']);
      await g(['config', 'user.email', 't@example.com']);
      await g(['config', 'user.name', 'T']);
      await g(['config', 'commit.gpgsign', 'false']);
      await g(['config', 'tag.gpgsign', 'false']);
    });
    tearDown(() => dir.deleteSync(recursive: true));

    test('no earlier deploy: latest commits only', () async {
      await commit('one (#1)');
      await commit('two (#2)');
      final n = await generateReleaseNotes(git,
          target: DeployTarget.android, flavor: 'prod', fallbackCount: 1);
      expect(n.sinceTag, isNull);
      expect(n.entries.map((e) => e.title), ['two']);
    });

    test('since the last record tag of the same target + flavor', () async {
      await commit('one (#1)');
      await g(['tag', '-a', 'deployed/android/prod/1.0.0+1', '-m', 'x']);
      await commit('two (#2)');
      await g(['tag', '-a', 'deployed/web/prod/1.0.0+2026.abc', '-m', 'x']);
      await commit('three (#3)');
      final android = await generateReleaseNotes(git,
          target: DeployTarget.android, flavor: 'prod');
      expect(android.sinceTag, 'deployed/android/prod/1.0.0+1');
      expect(android.entries.map((e) => e.title), ['three', 'two']);
      final web = await generateReleaseNotes(git,
          target: DeployTarget.web, flavor: 'prod');
      expect(web.entries.map((e) => e.title), ['three']);
    });

    test('merge commits give one entry per PR, not one per commit', () async {
      await commit('base');
      await g(['tag', '-a', 'deployed/android/prod/1.0.0+1', '-m', 'x']);
      await g(['checkout', '-q', '-b', 'feature']);
      await commit('wip 1');
      await commit('wip 2');
      await g(['checkout', '-q', 'main']);
      await g([
        'merge',
        '--no-ff',
        '-q',
        'feature',
        '-m',
        'Merge pull request #5 from o/feature',
        '-m',
        'Add dark mode',
      ]);
      final n = await generateReleaseNotes(git,
          target: DeployTarget.android, flavor: 'prod');
      expect(n.entries.length, 1);
      expect(n.entries.single.line, 'Add dark mode (#5)');
    });

    test('readGitInfo reports dirty trees', () async {
      await commit('base');
      expect((await readGitInfo(git)).dirty, isFalse);
      File('${dir.path}/new.txt').writeAsStringSync('x');
      final info = await readGitInfo(git);
      expect(info.dirty, isTrue);
      expect(info.branch, 'main');
      expect(info.shortCommit.length, 7);
    });
  });
}
