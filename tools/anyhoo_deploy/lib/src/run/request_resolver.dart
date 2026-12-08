import 'dart:io';

import 'package:path/path.dart' as p;

import '../config/deploy_config.dart';
import '../config/target.dart';
import '../git/git_client.dart';
import '../plan/plan.dart';
import '../release/tag_trigger.dart';
import '../version/app_version.dart';
import '../version/build_number.dart';
import 'app_distribution.dart';
import 'app_store_connect.dart';
import 'build_environment.dart';

/// The Firebase app id whose releases number this target's builds.
String? firebaseAppIdFor(FlavorConfig flavor, DeployTarget target) =>
    switch (target) {
      DeployTarget.android => flavor.android?.firebaseAppId,
      DeployTarget.ios => flavor.ios?.firebaseAppId,
      _ => null,
    };

/// Absolute path of the deploy service account, if configured.
String? serviceAccountFile(DeployConfig config, String root) {
  final path = config.secrets.serviceAccountPath;
  return path == null ? null : p.join(root, path);
}

/// Works out version, build number and git state for one deploy.
///
/// Version rules: pubspec is the source of the semver. A trigger [tag] must
/// agree with it (bump pubspec first), so there is one source of truth. An
/// explicit `+N` (from the tag, [versionOverride] or [explicitBuild]) fixes
/// the build number; otherwise it is resolved from App Distribution.
///
/// Set [resolveBuildNumber] to false to skip the lookup (used before secrets
/// are decrypted: the lookup needs the service account).
Future<DeployRequest> resolveRequest({
  required DeployConfig config,
  required String root,
  required DeployTarget target,
  required GitClient git,
  required BuildEnvironment environment,
  required DateTime now,
  String? flavorName,
  String? versionOverride,
  TagTrigger? tag,
  int? explicitBuild,
  int? latestBuildOverride,
  int runNumber = 1,
  LatestBuildLookup? lookup,
  LatestTestflightBuildLookup? testflightLookup,
  bool resolveBuildNumber = true,
  bool firebaseForce = false,
}) async {
  final flavor = config.flavor(flavorName);
  if (!flavor.supports(target)) {
    throw ArgumentError(
        "Flavor '${flavor.name}' has no ${target.name} section in the deploy config.");
  }

  final pubspecFile = File(p.join(root, config.appDirectory, 'pubspec.yaml'));
  if (!pubspecFile.existsSync()) {
    throw StateError('No pubspec.yaml at ${pubspecFile.path}');
  }
  final pubspecVersion = readPubspecVersion(pubspecFile.readAsStringSync());

  var version = pubspecVersion;
  int? explicit = explicitBuild;
  if (tag != null) {
    if (tag.version.name != pubspecVersion.name) {
      throw StateError('The tag says ${tag.version.name} but pubspec.yaml says '
          '${pubspecVersion.name}. Bump pubspec first '
          '(anyhoo_deploy version --bump ...) and re-tag.');
    }
    explicit ??= tag.version.build;
  }
  if (versionOverride != null) {
    final v = AppVersion.parse(versionOverride);
    version = v.withBuild(null);
    explicit ??= v.build;
  }

  BuildNumber? build;
  if (target.isTestflight && resolveBuildNumber) {
    // App Distribution knows nothing about TestFlight uploads; ask App Store
    // Connect. Without an answer a guess could collide, so require --build-number.
    final latest = latestBuildOverride ??
        await testflightLookup?.latestBuildNumber(
            bundleId: target == DeployTarget.macosTestflight
                ? flavor.macosTestflight!.bundleId
                : flavor.testflight!.bundleId);
    if (latest == null && explicit == null) {
      throw BuildNumberException(
          'Could not read the latest TestFlight build number. Set ASC_KEY_ID '
          'and ASC_ISSUER_ID (key in ~/.private_keys), or pass '
          '--build-number N, higher than the last upload.');
    }
    build = resolveMobileBuildNumber(
      pubspecBuild: pubspecVersion.build ?? 0,
      latestRemote: latest,
      explicit: explicit,
      runNumber: runNumber,
    );
  } else if (target.hasBuildNumber && resolveBuildNumber) {
    final appId = firebaseAppIdFor(flavor, target)!;
    final latest = latestBuildOverride ??
        await lookup?.latestBuildNumber(
          firebaseAppId: appId,
          serviceAccountPath: serviceAccountFile(config, root),
        );
    build = resolveMobileBuildNumber(
      pubspecBuild: pubspecVersion.build ?? 0,
      latestRemote: latest,
      explicit: explicit,
      runNumber: runNumber,
    );
  }

  return DeployRequest(
    target: target,
    flavor: flavor,
    version: version,
    buildNumber: build,
    git: await readGitInfo(git),
    now: now,
    environment: environment,
    firebaseForce: firebaseForce,
  );
}
