import '../config/target.dart';
import '../git/git_client.dart';
import 'tag_trigger.dart';

class ReleaseNoteEntry {
  const ReleaseNoteEntry({
    required this.commit,
    required this.title,
    this.pullRequest,
  });

  final String commit;
  final String title;
  final int? pullRequest;

  String get line => pullRequest == null || title.contains('#$pullRequest')
      ? title
      : '$title (#$pullRequest)';
}

class ReleaseNotes {
  const ReleaseNotes({
    required this.entries,
    this.sinceCommit,
    this.sinceTag,
  });

  final List<ReleaseNoteEntry> entries;

  /// Commit of the previous deploy, or null when there was none and the notes
  /// cover only the latest few commits.
  final String? sinceCommit;
  final String? sinceTag;

  bool get isEmpty => entries.isEmpty;

  /// Markdown bullets. When [maxChars] is exceeded the list is cut at a line
  /// boundary and ends with "…and N more" (App Distribution caps notes).
  String toMarkdown({int? maxChars}) {
    if (entries.isEmpty) return 'No changes since the last deploy.';
    final lines = [for (final e in entries) '- ${e.line}'];
    final full = lines.join('\n');
    if (maxChars == null || full.length <= maxChars) return full;
    final kept = <String>[];
    for (final line in lines) {
      final remaining = lines.length - kept.length - 1;
      final tail = remaining > 0 ? '\n- …and $remaining more' : '';
      if ([...kept, line].join('\n').length + tail.length > maxChars) break;
      kept.add(line);
    }
    return [...kept, '- …and ${lines.length - kept.length} more'].join('\n');
  }
}

final RegExp _mergePr = RegExp(r'^Merge pull request #(\d+)');
final RegExp _trailingPr = RegExp(r'\(#(\d+)\)\s*$');

/// Parses `git log` output produced with [_logFormat]. Exposed for tests.
List<ReleaseNoteEntry> parseLog(String raw) {
  final out = <ReleaseNoteEntry>[];
  for (final record in raw.split('\x1e')) {
    final text = record.trim();
    if (text.isEmpty) continue;
    final f = text.split('\x1f');
    if (f.length < 3) continue;
    final commit = f[0].trim();
    final parents = f[1].trim().isEmpty ? 0 : f[1].trim().split(' ').length;
    final subject = f[2].trim();
    final body = f.length > 3 ? f[3].trim() : '';

    final merge = _mergePr.firstMatch(subject);
    if (parents > 1 && merge != null) {
      // Merge-commit workflow: the PR title is the first body line.
      final title = body
          .split('\n')
          .map((l) => l.trim())
          .firstWhere((l) => l.isNotEmpty, orElse: () => subject);
      out.add(ReleaseNoteEntry(
          commit: commit, title: title, pullRequest: int.parse(merge[1]!)));
      continue;
    }
    // Squash-merge workflow: the subject already ends with (#123).
    final pr = _trailingPr.firstMatch(subject);
    out.add(ReleaseNoteEntry(
        commit: commit,
        title:
            pr == null ? subject : subject.substring(0, pr.start).trimRight(),
        pullRequest: pr == null ? null : int.parse(pr[1]!)));
  }
  return out;
}

const String _logFormat = '--format=%H%x1f%P%x1f%s%x1f%b%x1e';

/// Changes on the first-parent line of [ref] since the last deploy of
/// [target] + [flavor].
///
/// "Last deploy" is the newest `deployed/<target>/<flavor>/*` tag. First-parent
/// history is used so squash merges (one commit per PR) and merge commits
/// (one merge per PR) both yield one entry per PR.
Future<ReleaseNotes> generateReleaseNotes(
  GitClient git, {
  required DeployTarget target,
  required String flavor,
  String ref = 'HEAD',
  int fallbackCount = 20,
}) async {
  String? tag;
  String? since;
  final tags = (await git.run([
    'tag',
    '--list',
    recordTagPattern(target, flavor),
    '--sort=-creatordate',
  ]))
      .trim();
  if (tags.isNotEmpty) {
    tag = tags.split('\n').first.trim();
    since = (await git.run(['rev-list', '-n', '1', tag])).trim();
  }
  final raw = await git.run([
    'log',
    '--first-parent',
    _logFormat,
    if (since != null) '$since..$ref' else ...['-n', '$fallbackCount', ref],
  ]);
  return ReleaseNotes(
      entries: parseLog(raw), sinceCommit: since, sinceTag: tag);
}
