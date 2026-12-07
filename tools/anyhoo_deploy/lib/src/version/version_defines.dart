import '../git/git_client.dart';

/// `--dart-define` names the app reads to know what build it is. These replace
/// the old approach of rewriting `app_version.dart` and reverting it with git.
///
/// In Dart: `const version = String.fromEnvironment('APP_VERSION');`
const String defineVersion = 'APP_VERSION';
const String defineBuildNumber = 'APP_BUILD_NUMBER';
const String defineCommit = 'APP_COMMIT';
const String defineBranch = 'APP_BRANCH';
const String defineBuildDate = 'APP_BUILD_DATE';

/// Flutter arguments that stamp the build. [buildNumber] is null for targets
/// without one (web); [versionLabel] is what to show as the version.
List<String> versionDefineArgs({
  required String versionName,
  required int? buildNumber,
  required GitInfo git,
  required DateTime buildDate,
}) =>
    [
      '--dart-define=$defineVersion=$versionName',
      if (buildNumber != null) '--dart-define=$defineBuildNumber=$buildNumber',
      '--dart-define=$defineCommit=${git.commit}',
      '--dart-define=$defineBranch=${git.branch}',
      '--dart-define=$defineBuildDate=${buildDate.toUtc().toIso8601String()}',
    ];
