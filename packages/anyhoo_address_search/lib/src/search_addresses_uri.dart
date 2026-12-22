const _functionName = 'search-addresses';
const _region = 'us-central1';

/// Resolves the `searchAddresses` function URL.
///
/// With [useEmulator] it points at the Functions emulator on [emulatorPort] for [emulatorProjectId].
/// Otherwise it uses [deployedUrl], the Gen2 Cloud Run URL that `firebase deploy` prints (for example
/// `https://search-addresses-….a.run.app`). Returns null when a deployed build has no URL, so pass the
/// values from your `--dart-define`s.
Uri? searchAddressesUri({
  required bool useEmulator,
  required String deployedUrl,
  required String emulatorProjectId,
  required int emulatorPort,
  String host = '127.0.0.1',
}) {
  if (useEmulator) {
    return Uri(
      scheme: 'http',
      host: host,
      port: emulatorPort,
      path: '/$emulatorProjectId/$_region/$_functionName',
    );
  }
  final url = deployedUrl.trim();
  return url.isEmpty ? null : Uri.parse(url);
}
