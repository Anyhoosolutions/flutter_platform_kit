import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'build_info.dart';

enum BackendVersionFailure { notConfigured, unavailable }

class BackendVersionException implements Exception {
  const BackendVersionException(this.failure, [this.detail]);

  final BackendVersionFailure failure;
  final String? detail;

  @override
  String toString() => 'BackendVersionException($failure${detail == null ? '' : ': $detail'})';
}

/// Asks the public `getAppVersion` function (see `appVersionHandler` in the functions kit) which release the backend
/// is, as a [BuildInfo] for [DebugPage.loadBackend].
///
/// Uses `package:http` so it also works on web.
class BackendVersionRepository {
  BackendVersionRepository({required this.endpoint, http.Client? client, this.timeout = const Duration(seconds: 10)})
    : _client = client ?? http.Client();

  /// Null when the build has no backend address (for example the URL define is empty for this flavor).
  final Uri? endpoint;
  final http.Client _client;
  final Duration timeout;

  /// For `DebugPage(loadBackend: repository.loader)`: null when there is no [endpoint], which the page shows as
  /// "not configured".
  Future<BuildInfo> Function()? get loader => endpoint == null ? null : fetch;

  Future<BuildInfo> fetch() async {
    final uri = endpoint;
    if (uri == null) {
      throw const BackendVersionException(BackendVersionFailure.notConfigured);
    }
    try {
      final response = await _client.get(uri).timeout(timeout);
      if (response.statusCode != 200) {
        throw BackendVersionException(BackendVersionFailure.unavailable, 'HTTP ${response.statusCode}');
      }
      final body = jsonDecode(response.body);
      if (body is! Map<String, dynamic>) {
        throw const BackendVersionException(BackendVersionFailure.unavailable, 'unexpected response');
      }
      return BuildInfo.fromJson(body);
    } on BackendVersionException {
      rethrow;
    } on TimeoutException {
      throw const BackendVersionException(BackendVersionFailure.unavailable, 'timeout');
    } catch (error) {
      throw BackendVersionException(BackendVersionFailure.unavailable, '$error');
    }
  }
}
