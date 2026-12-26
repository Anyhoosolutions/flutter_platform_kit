import 'dart:convert';

import 'package:shelf/shelf.dart';

import 'internal_auth.dart';

/// Wraps [next] so it only runs for a POST carrying `Authorization: Bearer <secret>`.
///
/// [secret] is a function so the value is read per request: a Cloud Functions secret
/// (`defineSecret(...).value()`) can only be read while a request is being served. Other requests get the
/// response of `rejectUnlessInternal`. An empty secret rejects everyone.
///
/// Returns `Future<Response> Function(Request)`, not shelf's `Handler`, because that is what
/// `firebase.https.onRequest` takes.
///
/// ```dart
/// firebase.https.onRequest(
///   name: 'syncCollaborationAccess',
///   options: HttpsOptions(invoker: Invoker.public(), secrets: [INTERNAL_SECRET_KEY]),
///   internalOnly(() => INTERNAL_SECRET_KEY.value(), syncCollaborationAccessHandler(store: store)),
/// );
/// ```
Future<Response> Function(Request) internalOnly(String Function() secret, Handler next) {
  return (Request request) async => rejectUnlessInternal(request, secret()) ?? await next(request);
}

/// Reads the request body as a JSON object and builds a [T] from it.
///
/// Throws a [FormatException] when the body is not a JSON object or [fromJson] rejects it.
Future<T> readJson<T>(Request request, T Function(Map<String, dynamic>) fromJson) async {
  final Object? decoded;
  try {
    decoded = jsonDecode(await request.readAsString());
  } on FormatException catch (e) {
    throw FormatException('readJson: the body is not JSON: ${e.message}');
  }
  if (decoded is! Map<String, dynamic>) {
    throw const FormatException('readJson: the body is not a JSON object');
  }
  try {
    return fromJson(decoded);
  } catch (e) {
    throw FormatException('readJson: could not read the body: $e');
  }
}
