import 'dart:convert';

/// One deploy, successful or not. Written to `.anyhoo/build/record.json` and,
/// in CI, summarised on the run page. Later steps publish it to GitHub
/// Deployments.
class DeployRecord {
  const DeployRecord({
    required this.target,
    required this.flavor,
    required this.firebaseProjectId,
    required this.versionLabel,
    required this.versionName,
    required this.commit,
    required this.branch,
    required this.dirty,
    required this.buildSource,
    required this.startedAt,
    required this.finishedAt,
    required this.status,
    required this.toolVersion,
    required this.tag,
    this.buildNumber,
    this.ciRunId,
    this.ciRunUrl,
    this.artifactSha256,
    this.releaseNotes,
    this.url,
    this.error,
    this.failedStep,
    this.warnings = const [],
  });

  static const int schema = 1;

  final String target;
  final String flavor;
  final String firebaseProjectId;
  final String versionLabel;
  final String versionName;
  final int? buildNumber;
  final String commit;
  final String branch;
  final bool dirty;
  final String buildSource;
  final String? ciRunId;
  final String? ciRunUrl;
  final DateTime startedAt;
  final DateTime finishedAt;

  /// `success` or `failed`.
  final String status;
  final String? failedStep;
  final String? error;
  final String toolVersion;

  /// The `deployed/...` record tag (only pushed on success).
  final String tag;
  final String? artifactSha256;
  final String? releaseNotes;

  /// Where the deploy is visible (Hosting URL), when the CLI printed one.
  final String? url;
  final List<String> warnings;

  bool get success => status == 'success';

  Map<String, Object?> toJson() => {
        'schema': schema,
        'target': target,
        'flavor': flavor,
        'firebaseProjectId': firebaseProjectId,
        'versionLabel': versionLabel,
        'versionName': versionName,
        'buildNumber': buildNumber,
        'commit': commit,
        'branch': branch,
        'dirty': dirty,
        'buildSource': buildSource,
        'ciRunId': ciRunId,
        'ciRunUrl': ciRunUrl,
        'startedAt': startedAt.toUtc().toIso8601String(),
        'finishedAt': finishedAt.toUtc().toIso8601String(),
        'status': status,
        'failedStep': failedStep,
        'error': error,
        'toolVersion': toolVersion,
        'tag': tag,
        'artifactSha256': artifactSha256,
        'releaseNotes': releaseNotes,
        'url': url,
        'warnings': warnings,
      };

  String encode() => const JsonEncoder.withIndent('  ').convert(toJson());

  /// Markdown for `$GITHUB_STEP_SUMMARY`.
  String toSummaryMarkdown() {
    final icon = success ? '✅' : '❌';
    final b = StringBuffer()
      ..writeln('### $icon Deploy $status: $target / $flavor $versionLabel')
      ..writeln()
      ..writeln('| | |')
      ..writeln('|---|---|')
      ..writeln('| Firebase project | `$firebaseProjectId` |')
      ..writeln(
          '| Commit | `${commit.substring(0, commit.length < 7 ? commit.length : 7)}` on `$branch`${dirty ? ' (uncommitted changes)' : ''} |')
      ..writeln('| Tool | anyhoo_deploy $toolVersion |');
    if (url != null) b.writeln('| URL | $url |');
    if (!success) b.writeln('| Failed step | `$failedStep`: $error |');
    for (final w in warnings) {
      b.writeln('| Warning | $w |');
    }
    if (releaseNotes != null && releaseNotes!.isNotEmpty) {
      b
        ..writeln()
        ..writeln('**Changes**')
        ..writeln()
        ..writeln(releaseNotes);
    }
    return b.toString();
  }
}
