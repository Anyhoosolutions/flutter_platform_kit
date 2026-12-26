import 'dart:convert';

import 'package:anyhoo_models/anyhoo_models.dart';
import 'package:shelf/shelf.dart';

/// What this backend deploy is, built from [stamp].
///
/// `anyhoo_deploy` writes `deployed_version.g.dart` (a `Map<String, String>`) in the app just
/// before deploying, and the app passes that map here. Without a stamp (local runs, the
/// emulator) the defaults of [AppVersion] apply.
AppVersion deployedAppVersion(Map<String, String> stamp) => AppVersion(
  version: stamp['APP_VERSION'] ?? const AppVersion().version,
  buildNumber: stamp['APP_BUILD_NUMBER'] ?? '',
  buildDate: stamp['APP_BUILD_DATE'] ?? '',
  commitHash: stamp['APP_COMMIT'] ?? const AppVersion().commitHash,
  commitHashShort: stamp['APP_COMMIT_SHORT'] ?? const AppVersion().commitHashShort,
  branch: stamp['APP_BRANCH'] ?? '',
  flavor: stamp['APP_FLAVOR'] ?? '',
  releaseId: stamp['APP_RELEASE_ID'] ?? '',
  dirty: stamp['APP_DIRTY'] == 'true',
);

/// A handler that answers with the deployed version as JSON.
///
/// Returns `Future<Response> Function(Request)`, which `firebase.https.onRequest` takes and which is also a shelf
/// `Handler`.
///
/// ```dart
/// import 'deployed_version.g.dart';
/// firebase.https.onRequest(name: 'getAppVersion', options: ..., appVersionHandler(deployedVersion));
/// ```
Future<Response> Function(Request) appVersionHandler(Map<String, String> stamp) {
  return (Request request) async =>
      Response.ok(jsonEncode(deployedAppVersion(stamp).toJson()), headers: const {'content-type': 'application/json'});
}
