/// Where a deploy is running. Stamped into builds and records so a bug report
/// can be traced to the exact run.
class BuildEnvironment {
  const BuildEnvironment({this.ci = false, this.runId, this.runUrl});

  /// Reads GitHub Actions variables from [env] (pass `Platform.environment`).
  factory BuildEnvironment.fromMap(Map<String, String> env) {
    final ci = env['GITHUB_ACTIONS'] == 'true';
    final runId = ci ? env['GITHUB_RUN_ID'] : null;
    final repo = env['GITHUB_REPOSITORY'];
    final server = env['GITHUB_SERVER_URL'] ?? 'https://github.com';
    return BuildEnvironment(
      ci: ci,
      runId: runId,
      runUrl: runId != null && repo != null
          ? '$server/$repo/actions/runs/$runId'
          : null,
    );
  }

  final bool ci;
  final String? runId;

  /// Full URL of the run. Kept in records only, never stamped into apps (it
  /// would reveal the repository name in a public web bundle).
  final String? runUrl;

  /// `ci` or `local`.
  String get source => ci ? 'ci' : 'local';
}
