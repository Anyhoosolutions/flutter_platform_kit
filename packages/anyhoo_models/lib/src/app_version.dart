/// Build information.
///
/// In an app build the values come from `--dart-define`s that `anyhoo_deploy`
/// passes (`APP_VERSION`, `APP_BUILD_NUMBER`, ...). A plain `flutter run` shows
/// the defaults. The backend can't take `--dart-define`, so it builds an
/// instance from a generated file instead (see `functions/lib/appVersion`).
class AppVersion {
  const AppVersion({
    this.version = const String.fromEnvironment('APP_VERSION', defaultValue: 'dev'),
    this.buildNumber = const String.fromEnvironment('APP_BUILD_NUMBER'),
    this.buildDate = const String.fromEnvironment('APP_BUILD_DATE'),
    this.commitHash = const String.fromEnvironment('APP_COMMIT', defaultValue: 'unknown'),
    this.commitHashShort = const String.fromEnvironment('APP_COMMIT_SHORT', defaultValue: 'unknown'),
    this.branch = const String.fromEnvironment('APP_BRANCH'),
    this.flavor = const String.fromEnvironment('APP_FLAVOR'),
    this.releaseId = const String.fromEnvironment('APP_RELEASE_ID'),
    this.dirty = const bool.fromEnvironment('APP_DIRTY'),
  });

  /// Reads what the backend's `getAppVersion` returns. Missing or mistyped
  /// fields fall back to the defaults, so an older backend still parses.
  factory AppVersion.fromJson(Map<String, dynamic> json) {
    const defaults = AppVersion();
    String text(String key, String fallback) => json[key] is String ? json[key] as String : fallback;
    return AppVersion(
      version: text('version', defaults.version),
      buildNumber: text('buildNumber', ''),
      buildDate: text('buildDate', ''),
      commitHash: text('commitHash', defaults.commitHash),
      commitHashShort: text('commitHashShort', defaults.commitHashShort),
      branch: text('branch', ''),
      flavor: text('flavor', ''),
      releaseId: text('releaseId', ''),
      dirty: json['dirty'] == true,
    );
  }

  /// Semantic version, e.g. `1.2.3`.
  final String version;

  /// Empty for web and local runs.
  final String buildNumber;
  final String buildDate;
  final String commitHash;
  final String commitHashShort;
  final String branch;
  final String flavor;

  /// The deploy's record tag, e.g. `deployed/android/prod/1.2.3+45`.
  final String releaseId;

  /// Built from a tree with uncommitted changes.
  final bool dirty;

  Map<String, dynamic> toJson() => {
    'version': version,
    'buildNumber': buildNumber,
    'buildDate': buildDate,
    'commitHash': commitHash,
    'commitHashShort': commitHashShort,
    'branch': branch,
    'flavor': flavor,
    'releaseId': releaseId,
    'dirty': dirty,
  };
}
