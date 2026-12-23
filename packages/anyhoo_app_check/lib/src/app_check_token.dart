import 'package:logging/logging.dart';

import 'app_check_platform.dart';

final _log = Logger('AppCheck');

/// The header an App Check token is sent in.
const appCheckHeaderName = 'X-Firebase-AppCheck';

/// The current App Check token, or null when there is none or fetching it failed (never throws).
///
/// For HTTP requests to our own functions that are not callables. Callables send the token themselves.
Future<String?> appCheckToken({AppCheckPlatform? platform}) async {
  try {
    final token = await (platform ?? FirebaseAppCheckPlatform()).getToken();
    return token == null || token.isEmpty ? null : token;
  } catch (e) {
    _log.warning('Could not get an App Check token: $e');
    return null;
  }
}

/// `{X-Firebase-AppCheck: <token>}`, or an empty map when there is no token. Add it to the headers of a request.
Future<Map<String, String>> appCheckHeaders({AppCheckPlatform? platform}) async {
  final token = await appCheckToken(platform: platform);
  return {appCheckHeaderName: ?token};
}
