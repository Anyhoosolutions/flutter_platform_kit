import 'dart:convert';

import 'package:shelf/shelf.dart';

/// Checks an App Check token and throws when it is not valid.
///
/// With the Admin SDK: `(token) => FirebaseApp.instance.appCheck().verifyToken(token)`. It is passed in, so this
/// package does not depend on the Admin SDK and tests can fake it.
typedef AppCheckTokenVerifier = Future<void> Function(String token);

/// The header the app sends its App Check token in. See `appCheckHeaders` in `anyhoo_app_check`.
const appCheckHeader = 'X-Firebase-AppCheck';

/// Rejects a request that is not a POST carrying a valid App Check token in `X-Firebase-AppCheck`.
///
/// For plain HTTP functions, as callables and Firebase services are enforced in the console or with
/// `enforceAppCheck`. Returns null when the request may proceed, like [rejectUnlessInternal]:
///
/// - 405 when it is not a POST.
/// - 401 when the header is missing or empty.
/// - 403 when [verify] throws, for any reason (bad signature, expired, wrong project, JWKS unreachable). The
///   check fails closed, so a verifier that is down does not let everyone through.
///
/// ```dart
/// final rejected = await rejectUnlessAppCheck(request, (token) => app.appCheck().verifyToken(token));
/// if (rejected != null) return rejected;
/// ```
///
/// This does not stop a captured token from being replayed until it expires. Use `verifyToken(token,
/// VerifyAppCheckTokenOptions(consume: true))` with limited-use tokens for the most expensive endpoints.
Future<Response?> rejectUnlessAppCheck(Request request, AppCheckTokenVerifier verify) async {
  if (request.method != 'POST') {
    return Response(405);
  }
  final token = request.headers[appCheckHeader];
  if (token == null || token.isEmpty) {
    return _json(401, 'app-check-token-missing');
  }
  try {
    await verify(token);
  } catch (_) {
    return _json(403, 'app-check-token-invalid');
  }
  return null;
}

Response _json(int status, String error) =>
    Response(status, body: jsonEncode({'error': error}), headers: {'content-type': 'application/json'});
