import 'dart:convert';

import 'package:anyhoo_address_search_models/anyhoo_address_search_models.dart';
import 'package:http/http.dart' as http;

class GeoapifyGeocoder {
  GeoapifyGeocoder({required this.apiKey, http.Client? httpClient})
    : _httpClient = httpClient ?? http.Client();

  final String apiKey;
  final http.Client _httpClient;

  Future<List<GeocodingResult>> search(String query) async {
    final uri = Uri.https('api.geoapify.com', '/v1/geocode/search', {
      'text': query,
      'format': 'json',
      'limit': '8',
      'apiKey': apiKey,
    });

    final response = await _httpClient.get(
      uri,
      headers: const {
        'Accept': 'application/json',
        'User-Agent': 'anyhoo-address-search/1.0',
      },
    );

    if (response.statusCode != 200) {
      throw StateError('Geoapify returned ${response.statusCode}');
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      return const [];
    }
    return parseGeoapifyResults(decoded);
  }
}

List<GeocodingResult> parseGeoapifyResults(Map<String, dynamic> json) {
  final results = json['results'];
  if (results is! List<dynamic>) {
    return const [];
  }

  final hits = <GeocodingResult>[];
  for (final result in results) {
    if (result is! Map<String, dynamic>) {
      continue;
    }
    final formatted = result['formatted'] as String?;
    final lat = (result['lat'] as num?)?.toDouble();
    final lon = (result['lon'] as num?)?.toDouble();
    if (formatted == null || formatted.isEmpty || lat == null || lon == null) {
      continue;
    }
    hits.add(
      GeocodingResult(displayName: formatted, latitude: lat, longitude: lon),
    );
  }
  return hits;
}
