import 'dart:convert';
import 'dart:io';

import 'package:googleapis_auth/auth_io.dart';
import 'package:http/http.dart' as http;

/// Finds the highest build number already distributed for an app, so the next
/// build can be numbered above it.
abstract class LatestBuildLookup {
  /// Highest `buildVersion` of [firebaseAppId]'s releases (0 when there are
  /// none), or null when it could not be read (no credentials, no permission,
  /// network).
  Future<int?> latestBuildNumber({
    required String firebaseAppId,
    required String? serviceAccountPath,
  });
}

typedef AuthenticatedClientFactory = Future<http.Client> Function(
    String serviceAccountPath);

Future<http.Client> _serviceAccountClient(String path) async {
  final credentials = ServiceAccountCredentials.fromJson(
      jsonDecode(File(path).readAsStringSync()));
  return clientViaServiceAccount(
      credentials, ['https://www.googleapis.com/auth/cloud-platform']);
}

/// Reads releases through the Firebase App Distribution REST API using the
/// deploy service account (needs the App Distribution Viewer or Admin role).
class AppDistributionLookup implements LatestBuildLookup {
  AppDistributionLookup({AuthenticatedClientFactory? clientFactory, this.log})
      : _clientFactory = clientFactory ?? _serviceAccountClient;

  final AuthenticatedClientFactory _clientFactory;
  final void Function(String message)? log;

  @override
  Future<int?> latestBuildNumber({
    required String firebaseAppId,
    required String? serviceAccountPath,
  }) async {
    // App id looks like 1:<project number>:android:<hash>.
    final parts = firebaseAppId.split(':');
    final projectNumber = parts.length > 1 ? parts[1] : '';
    if (!RegExp(r'^\d+$').hasMatch(projectNumber)) {
      log?.call('Cannot read the project number from "$firebaseAppId".');
      return null;
    }
    if (serviceAccountPath == null || !File(serviceAccountPath).existsSync()) {
      log?.call('No service account file; cannot look up App Distribution.');
      return null;
    }
    http.Client? client;
    try {
      client = await _clientFactory(serviceAccountPath);
      var highest = 0;
      String? pageToken;
      do {
        final uri = Uri.https('firebaseappdistribution.googleapis.com',
            '/v1/projects/$projectNumber/apps/$firebaseAppId/releases', {
          'pageSize': '100',
          if (pageToken != null) 'pageToken': pageToken,
        });
        final response = await client.get(uri);
        if (response.statusCode != 200) {
          log?.call('App Distribution answered ${response.statusCode} '
              '(needs the App Distribution Viewer or Admin role).');
          return null;
        }
        final body = jsonDecode(response.body) as Map<String, Object?>;
        for (final r in (body['releases'] as List<Object?>? ?? const [])) {
          final v = int.tryParse('${(r as Map)['buildVersion']}');
          if (v != null && v > highest) highest = v;
        }
        pageToken = body['nextPageToken'] as String?;
        if (pageToken != null && pageToken.isEmpty) pageToken = null;
      } while (pageToken != null);
      return highest;
    } catch (e) {
      log?.call('App Distribution lookup failed: $e');
      return null;
    } finally {
      client?.close();
    }
  }
}
