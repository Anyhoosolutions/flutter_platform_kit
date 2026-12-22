import 'dart:convert';

import 'package:anyhoo_address_search_functions/anyhoo_address_search_functions.dart';
import 'package:anyhoo_address_search_models/anyhoo_address_search_models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test(
    'GeoapifyGeocoder sends the key and query and parses the hits',
    () async {
      late Uri requested;
      final client = MockClient((request) async {
        requested = request.url;
        return http.Response(
          jsonEncode({
            'results': [
              {'formatted': 'Paris, France', 'lat': 48.85, 'lon': 2.35},
            ],
          }),
          200,
        );
      });

      final hits = await GeoapifyGeocoder(
        apiKey: 'k',
        httpClient: client,
      ).search('paris');

      expect(requested.host, 'api.geoapify.com');
      expect(requested.queryParameters['text'], 'paris');
      expect(requested.queryParameters['apiKey'], 'k');
      expect(hits, [
        const GeocodingResult(
          displayName: 'Paris, France',
          latitude: 48.85,
          longitude: 2.35,
        ),
      ]);
    },
  );

  test('GeoapifyGeocoder throws on a non-200 response', () {
    final client = MockClient((_) async => http.Response('', 500));
    expect(
      () => GeoapifyGeocoder(apiKey: 'k', httpClient: client).search('x'),
      throwsStateError,
    );
  });
}
