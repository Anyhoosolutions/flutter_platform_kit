import 'dart:convert';

import 'package:shelf/shelf.dart';

/// Rejects a request that is not a POST carrying `Authorization: Bearer <secret>`.
///
/// Returns null when the request may proceed. An empty [secret] is always rejected,
/// so a function whose secret failed to load does not accept every caller.
Response? rejectUnlessInternal(Request request, String secret) {
  if (request.method != 'POST') {
    return Response(405);
  }
  if (secret.isEmpty || request.headers['authorization'] != 'Bearer $secret') {
    return Response.unauthorized(
      jsonEncode({'error': 'unauthorized'}),
      headers: {'content-type': 'application/json'},
    );
  }
  return null;
}
