import 'dart:async';
import 'dart:convert';

import 'package:anyhoo_address_search_models/anyhoo_address_search_models.dart';
import 'package:http/http.dart' as http;
import 'package:anyhoo_address_search/src/geocoding_exception.dart';
import 'package:anyhoo_address_search/src/geocoding_repository.dart';

/// Calls the `searchAddresses` Cloud Function with the user's Firebase ID token.
///
/// [idToken] returns the signed-in user's token, for example
/// `() => FirebaseAuth.instance.currentUser?.getIdToken()`.
///
/// Uses `package:http` so it also works on web.
class HttpGeocodingRepository implements GeocodingRepository {
  HttpGeocodingRepository({
    required this.endpoint,
    required this._idToken,
    http.Client? client,
    this.timeout = const Duration(seconds: 20),
  }) : _client = client ?? http.Client();

  /// Null when the URL is not configured for this flavor, which fails searches with `notConfigured`.
  final Uri? endpoint;
  final Future<String?> Function() _idToken;
  final http.Client _client;
  final Duration timeout;

  @override
  Future<List<GeocodingResult>> search(String query) async {
    final uri = endpoint;
    if (uri == null) {
      throw const GeocodingException(
        GeocodingFailure.notConfigured,
        'The searchAddresses URL is not configured. Copy the Gen2 URL from `firebase deploy` into the flavor config.',
      );
    }

    final String? token;
    try {
      token = await _idToken();
    } catch (error) {
      throw GeocodingException(
        GeocodingFailure.unauthenticated,
        'Could not get auth token ($error)',
      );
    }
    if (token == null || token.isEmpty) {
      throw const GeocodingException(GeocodingFailure.unauthenticated);
    }

    final http.Response response;
    try {
      response = await _client
          .post(
            uri,
            headers: {
              'content-type': 'application/json',
              'authorization': 'Bearer $token',
            },
            body: jsonEncode({'query': query}),
          )
          .timeout(timeout);
    } on TimeoutException {
      throw GeocodingException(
        GeocodingFailure.failed,
        'Timed out waiting for $uri',
      );
    } catch (error) {
      throw GeocodingException(
        GeocodingFailure.failed,
        'Could not reach $uri ($error)',
      );
    }

    if (response.statusCode != 200) {
      throw GeocodingException.fromResponse(response.statusCode, response.body);
    }
    return AddressSearchResponse.fromData(jsonDecode(response.body)).results;
  }
}
