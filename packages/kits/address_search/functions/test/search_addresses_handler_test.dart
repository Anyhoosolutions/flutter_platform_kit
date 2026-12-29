import 'dart:convert';

import 'package:anyhoo_address_search_functions/anyhoo_address_search_functions.dart';
import 'package:anyhoo_functions_core/anyhoo_functions_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shelf/shelf.dart';

Request _post(String query) =>
    Request('POST', Uri.parse('http://localhost/searchAddresses'), body: jsonEncode({'query': query}));

void main() {
  test('on the emulator it serves fixed places without reading the key, and charges the quota', () async {
    final store = InMemoryDocumentStore();
    final handler = searchAddressesHandler(
      store: () => store,
      apiKey: () => throw StateError('the key must not be read'),
      authenticate: (_) async => 'u1',
      useFake: () => true,
    );

    final response = await handler(_post('stock'));

    expect(response.statusCode, 200);
    final body = jsonDecode(await response.readAsString()) as Map<String, dynamic>;
    expect((body['results'] as List).single['displayName'], 'Stockholm, Sweden');
    expect(await store.getData('quotaConfig/geocoding'), isNotNull);
  });

  test('an empty key is a 500 and charges nothing', () async {
    final store = InMemoryDocumentStore();
    final handler = searchAddressesHandler(
      store: () => store,
      apiKey: () => '',
      authenticate: (_) async => 'u1',
      useFake: () => false,
    );

    final response = await handler(_post('stock'));

    expect(response.statusCode, 500);
    expect(await store.getData('quotaConfig/geocoding'), isNull);
  });

  test('a caller who is not signed in gets a 401', () async {
    final handler = searchAddressesHandler(
      store: InMemoryDocumentStore.new,
      apiKey: () => '',
      authenticate: (_) async => null,
      useFake: () => true,
    );

    expect((await handler(_post('stock'))).statusCode, 401);
  });
}
