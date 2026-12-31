/// What a build is: the version, when and from which commit and branch it was made.
///
/// A plain class so the package does not depend on any app's version model; apps map their own in one line.
class BuildInfo {
  const BuildInfo({required this.version, this.buildDate = '', this.commitHash = '', this.branch = ''});

  /// Reads the JSON the `getAppVersion` function returns; a missing field becomes empty.
  factory BuildInfo.fromJson(Map<String, dynamic> json) => BuildInfo(
    version: json['version'] as String? ?? '',
    buildDate: json['buildDate'] as String? ?? '',
    commitHash: json['commitHash'] as String? ?? '',
    branch: json['branch'] as String? ?? '',
  );

  final String version;

  /// Usually an ISO date; see [formatBuildDate].
  final String buildDate;
  final String commitHash;
  final String branch;

  String get commitHashShort => commitHash.length > 7 ? commitHash.substring(0, 7) : commitHash;
}

/// What an unstamped build (a plain `flutter run`) reports for commit and branch: a placeholder the deploy replaces.
const unstampedValue = 'AUTO_GENERATED';

/// The build date as local `yyyy-MM-dd HH:mm`; the raw text when it is not a date (an unstamped build has none).
String formatBuildDate(String raw) {
  final parsed = DateTime.tryParse(raw);
  if (parsed == null) return raw;
  final d = parsed.toLocal();
  String two(int n) => n.toString().padLeft(2, '0');
  return '${d.year}-${two(d.month)}-${two(d.day)} ${two(d.hour)}:${two(d.minute)}';
}

/// True when both are stamped and from the same commit.
bool sameCommit(BuildInfo a, BuildInfo b) =>
    a.commitHash != unstampedValue && a.commitHash.isNotEmpty && a.commitHash == b.commitHash;

/// Plain text for a bug report: what this build is, and the backend if known.
/// Contains nothing private: no user, no device, no project secrets.
String debugInfoText(BuildInfo app, {BuildInfo? backend}) {
  String section(String title, BuildInfo v) => [
    title,
    '  version: ${v.version}',
    '  built: ${v.buildDate}',
    '  commit: ${v.commitHash}',
    '  branch: ${v.branch}',
  ].join('\n');

  return [section('App', app), if (backend != null) section('Backend', backend)].join('\n');
}
