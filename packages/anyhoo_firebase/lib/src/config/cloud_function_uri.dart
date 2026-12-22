/// The URL of an HTTP Cloud Function (Gen2), for the emulator or for a deployed project.
///
/// With [useEmulator] it points at the functions emulator:
/// `http://<host>:<emulatorPort>/<emulatorProjectId>/<region>/<functionName>`.
///
/// Otherwise it is [deployedUrl], the Gen2 Cloud Run URL that `firebase deploy` prints. The app reads that with
/// `const String.fromEnvironment(...)`, because such lookups only work with a literal in the app's own code.
///
/// Throws a [StateError] when [deployedUrl] is needed and empty, with [deployedUrlName] in the message so the fix is
/// obvious.
Uri cloudFunctionUri({
  required String functionName,
  required bool useEmulator,
  String region = 'us-central1',
  int? emulatorPort,
  String? emulatorProjectId,
  String emulatorHost = '127.0.0.1',
  String? deployedUrl,
  String deployedUrlName = 'the deployed function URL',
}) {
  if (useEmulator) {
    if (emulatorPort == null || emulatorProjectId == null) {
      throw ArgumentError(
        'emulatorPort and emulatorProjectId are required when useEmulator is true.',
      );
    }
    return Uri(
      scheme: 'http',
      host: emulatorHost,
      port: emulatorPort,
      path: '/$emulatorProjectId/$region/$functionName',
    );
  }

  final url = deployedUrl ?? '';
  if (url.isEmpty) {
    throw StateError(
      '$deployedUrlName is not configured. Copy the Gen2 URL from `firebase deploy` into the app config.',
    );
  }
  return Uri.parse(url);
}
