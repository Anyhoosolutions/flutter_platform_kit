import 'dart:convert';

import 'package:anyhoo_address_search/anyhoo_address_search.dart';
import 'package:anyhoo_address_search_models/anyhoo_address_search_models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

final _endpoint = Uri.parse('https://example.test/search');

HttpGeocodingRepository _repo(
  http.Client client, {
  bool configured = true,
  String? token = 'tok',
}) => HttpGeocodingRepository(
  endpoint: configured ? _endpoint : null,
  idToken: () async => token,
  client: client,
);

Future<GeocodingFailure> _failureOf(Future<Object?> call) async {
  try {
    await call;
  } on GeocodingException catch (e) {
    return e.failure;
  }
  throw StateError('expected a GeocodingException');
}

void main() {
  test('posts the query with the bearer token and parses results', () async {
    late http.Request seen;
    final repo = _repo(
      MockClient((request) async {
        seen = request;
        return http.Response(
          jsonEncode({
            'results': [
              {'displayName': 'Paris', 'latitude': 48.85, 'longitude': 2.35},
            ],
          }),
          200,
        );
      }),
    );

    final results = await repo.search('paris');

    expect(seen.headers['authorization'], 'Bearer tok');
    expect(jsonDecode(seen.body), {'query': 'paris'});
    expect(results, [
      const GeocodingResult(
        displayName: 'Paris',
        latitude: 48.85,
        longitude: 2.35,
      ),
    ]);
  });

  test('maps status codes to failures', () async {
    Future<GeocodingFailure> failureFor(int status, [Object? body]) =>
        _failureOf(
          _repo(
            MockClient(
              (_) async => http.Response(jsonEncode(body ?? {}), status),
            ),
          ).search('x'),
        );

    expect(await failureFor(401), GeocodingFailure.unauthenticated);
    expect(
      await failureFor(429, {'reason': 'userLimit'}),
      GeocodingFailure.userQuota,
    );
    expect(
      await failureFor(429, {'reason': 'disabled'}),
      GeocodingFailure.globalQuota,
    );
    expect(await failureFor(503), GeocodingFailure.globalQuota);
    expect(await failureFor(502), GeocodingFailure.failed);
  });

  test('fails without a URL or a token, without calling the network', () async {
    final client = MockClient((_) async => throw StateError('no network'));

    expect(
      await _failureOf(_repo(client, configured: false).search('x')),
      GeocodingFailure.notConfigured,
    );
    expect(
      await _failureOf(_repo(client, token: null).search('x')),
      GeocodingFailure.unauthenticated,
    );
  });

  test('searchAddressesUri picks the emulator or the deployed URL', () {
    expect(
      searchAddressesUri(
        useEmulator: true,
        deployedUrl: '',
        emulatorProjectId: 'demo-x',
        emulatorPort: 5001,
      ),
      Uri.parse('http://127.0.0.1:5001/demo-x/us-central1/search-addresses'),
    );
    expect(
      searchAddressesUri(
        useEmulator: false,
        deployedUrl: ' https://a.run.app ',
        emulatorProjectId: 'p',
        emulatorPort: 1,
      ),
      Uri.parse('https://a.run.app'),
    );
    expect(
      searchAddressesUri(
        useEmulator: false,
        deployedUrl: '',
        emulatorProjectId: 'p',
        emulatorPort: 1,
      ),
      isNull,
    );
  });
}
