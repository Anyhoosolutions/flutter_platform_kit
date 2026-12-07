import '../git/git_client.dart';
import '../run/build_environment.dart';
import 'tool_version.dart';

/// `--dart-define` names the app reads to know what build it is. These replace
/// the old approach of rewriting `app_version.dart` and reverting it with git.
///
/// In Dart: `const version = String.fromEnvironment('APP_VERSION');`
///
/// Everything here ends up inside the shipped binary; for web that means it is
/// public. Nothing private (hostnames, user names, paths, repo URLs) goes in.
const String defineVersion = 'APP_VERSION';
const String defineBuildNumber = 'APP_BUILD_NUMBER';
const String defineCommit = 'APP_COMMIT';
const String defineBranch = 'APP_BRANCH';
const String defineBuildDate = 'APP_BUILD_DATE';
const String defineFlavor = 'APP_FLAVOR';
const String defineFirebaseProject = 'APP_FIREBASE_PROJECT';

/// `true` when built from a tree with uncommitted changes.
const String defineDirty = 'APP_DIRTY';

/// `local` or `ci`.
const String defineBuildSource = 'APP_BUILD_SOURCE';
const String defineCiRunId = 'APP_CI_RUN_ID';

/// The deploy's record tag, e.g. `deployed/android/prod/1.2.3+46`: links a bug
/// report straight to the deploy record.
const String defineReleaseId = 'APP_RELEASE_ID';
const String defineToolVersion = 'APP_TOOL_VERSION';

/// Flutter arguments that stamp the build. [buildNumber] is null for targets
/// without one (web).
List<String> versionDefineArgs({
  required String versionName,
  required int? buildNumber,
  required GitInfo git,
  required DateTime buildDate,
  required String flavor,
  required String firebaseProject,
  required BuildEnvironment environment,
  required String releaseId,
}) =>
    [
      '--dart-define=$defineVersion=$versionName',
      if (buildNumber != null) '--dart-define=$defineBuildNumber=$buildNumber',
      '--dart-define=$defineCommit=${git.commit}',
      '--dart-define=$defineBranch=${git.branch}',
      '--dart-define=$defineDirty=${git.dirty}',
      '--dart-define=$defineBuildDate=${buildDate.toUtc().toIso8601String()}',
      '--dart-define=$defineFlavor=$flavor',
      '--dart-define=$defineFirebaseProject=$firebaseProject',
      '--dart-define=$defineBuildSource=${environment.source}',
      if (environment.runId != null)
        '--dart-define=$defineCiRunId=${environment.runId}',
      '--dart-define=$defineReleaseId=$releaseId',
      '--dart-define=$defineToolVersion=$anyhooDeployVersion',
    ];
