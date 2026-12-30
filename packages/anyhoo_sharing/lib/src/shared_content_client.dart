import 'dart:async';
import 'dart:convert';

import 'package:anyhoo_sharing/src/shared_content_request.dart';
import 'package:anyhoo_sharing/src/shared_save_result.dart';
import 'package:http/http.dart' as http;

/// Posts a [SharedContentRequest] to a cloud function, signed in with the user's Firebase ID token.
///
/// It never throws: a failure comes back as a [SharedSaveResult] with a message the app can show. Status code 0 means
/// the request did not get an answer (no function URL, no connection, timeout).
class SharedContentClient {
  SharedContentClient({
    required this.endpoint,
    required this.idToken,
    http.Client? client,
    this.timeout = const Duration(seconds: 55),
    this.notConfiguredMessage,
  }) : _client = client ?? http.Client();

  /// The function to call. `cloudFunctionUri` in `anyhoo_firebase` builds it. Null when it is not configured for this
  /// build: every save then fails with status code 0 and [notConfiguredMessage], and nothing is sent.
  final Uri? endpoint;

  /// Shown when [endpoint] is null, such as which setting is missing.
  final String? notConfiguredMessage;

  /// The current user's Firebase ID token, or null when nobody is signed in.
  final Future<String?> Function() idToken;

  final Duration timeout;
  final http.Client _client;

  /// Saves each request, one after the other so the function's quota is not hit all at once. The results are in the
  /// same order as [requests], and one failing does not stop the rest.
  Future<List<SharedSaveResult>> saveAll(List<SharedContentRequest> requests) async {
    final results = <SharedSaveResult>[];
    for (final request in requests) {
      results.add(await save(request));
    }
    return results;
  }

  Future<SharedSaveResult> save(SharedContentRequest request) async {
    final endpoint = this.endpoint;
    if (endpoint == null) {
      return SharedSaveResult(
        statusCode: 0,
        body: notConfiguredMessage ?? 'The function URL for saving shared content is not configured.',
      );
    }
    final String token;
    try {
      token = await idToken() ?? '';
    } catch (error) {
      return SharedSaveResult(statusCode: 401, body: 'Could not get auth token ($error).');
    }
    if (token.isEmpty) {
      return const SharedSaveResult(statusCode: 401, body: 'Sign in required to save shared content.');
    }

    try {
      final response = await _client
          .post(
            endpoint,
            headers: {'content-type': 'application/json', 'authorization': 'Bearer $token'},
            body: jsonEncode(request.toJson()),
          )
          .timeout(timeout);
      return _resultFrom(response);
    } on TimeoutException {
      return SharedSaveResult(
        statusCode: 0,
        body: 'Timed out waiting for $endpoint. The cloud function may still be fetching the link.',
      );
    } on http.ClientException catch (error) {
      final local = endpoint.host == '127.0.0.1' || endpoint.host == 'localhost';
      final hint = local
          ? ' Start the functions emulator, then run adb reverse tcp:${endpoint.port} tcp:${endpoint.port}.'
          : ' Check that the function is deployed for this project.';
      return SharedSaveResult(statusCode: 0, body: 'Could not reach $endpoint.$hint (${error.message})');
    }
  }

  SharedSaveResult _resultFrom(http.Response response) {
    final body = response.body;
    final status = response.statusCode;
    if (status == 429 || status == 503) {
      return SharedSaveResult(statusCode: status, body: _errorField(body) ?? body);
    }
    if (status == 504 || body.toLowerCase().contains('upstream request timeout')) {
      return SharedSaveResult(
        statusCode: status,
        body: 'The save function timed out while fetching or parsing the shared link. Try again.',
      );
    }
    return SharedSaveResult(statusCode: status, body: body);
  }

  /// Closes the HTTP client. Call it when the client is no longer needed.
  void close() => _client.close();
}

/// The `error` text of a JSON error body, or null when the body is not that.
String? _errorField(String body) {
  try {
    final decoded = jsonDecode(body);
    if (decoded is Map && decoded['error'] is String) {
      return decoded['error'] as String;
    }
  } catch (_) {
    // Not JSON: the caller falls back to the raw body.
  }
  return null;
}
