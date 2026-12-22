import 'dart:convert';

import 'package:anyhoo_functions_core/anyhoo_functions_core.dart';
import 'package:anyhoo_address_search_functions/anyhoo_address_search_functions.dart';
import 'package:anyhoo_address_search_models/anyhoo_address_search_models.dart';
import 'package:anyhoo_quota_functions/anyhoo_quota_functions.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shelf/shelf.dart';

const _stockholm = GeocodingResult(
  displayName: 'Stockholm, Sweden',
  latitude: 59.3,
  longitude: 18.0,
);

Request _post(Object? body, {String method = 'POST'}) {
  return Request(
    method,
    Uri.parse('http://localhost/searchAddresses'),
    body: body is String ? body : jsonEncode(body),
  );
}

Future<Map<String, dynamic>> _body(Response response) async {
  return jsonDecode(await response.readAsString()) as Map<String, dynamic>;
}

void main() {
  quotaConsumerTests();
  group('searchFakeAddresses', () {
    test('matches display names', () async {
      final hits = await searchFakeAddresses('stock');

      expect(hits, hasLength(1));
      expect(hits.single.displayName, 'Stockholm, Sweden');
      expect(hits.single.latitude, 59.3293);
      expect(hits.single.longitude, 18.0686);
    });

    test('returns nothing for an unknown query', () async {
      expect(await searchFakeAddresses('zzzz'), isEmpty);
    });
  });

  test(
    'parseGeoapifyResults maps formatted lat lon and skips incomplete hits',
    () {
      final hits = parseGeoapifyResults({
        'results': [
          {'formatted': 'Stockholm, Sweden', 'lat': 59.3293, 'lon': 18.0686},
          {'formatted': 'incomplete'},
        ],
      });

      expect(hits, [
        const GeocodingResult(
          displayName: 'Stockholm, Sweden',
          latitude: 59.3293,
          longitude: 18.0686,
        ),
      ]);
    },
  );

  group('AddressSearchService', () {
    test('consumes quota then searches the trimmed query', () async {
      final charged = <String>[];
      final service = AddressSearchService(
        consumeQuota: (uid) async => charged.add(uid),
        search: (query) async {
          expect(query, 'Stockholm');
          return const [_stockholm];
        },
      );

      expect(await service.run(uid: 'user-1', query: '  Stockholm  '), [
        _stockholm,
      ]);
      expect(charged, ['user-1']);
    });

    test('does not search when the quota is denied', () async {
      final service = AddressSearchService(
        consumeQuota: (_) async =>
            throw QuotaException(QuotaDenialReason.userLimit, 'limit'),
        search: (_) async => throw StateError('should not search'),
      );

      expect(
        () => service.run(uid: 'user-1', query: 'Paris'),
        throwsA(isA<QuotaException>()),
      );
    });
  });

  group('handleSearchAddresses', () {
    AddressSearchService service({
      ConsumeGeocodingQuota? consumeQuota,
      AddressSearch? search,
    }) {
      return AddressSearchService(
        consumeQuota: consumeQuota ?? (_) async {},
        search: search ?? (_) async => const [_stockholm],
      );
    }

    Future<String?> signedIn(Request _) async => 'user-1';
    Future<String?> signedOut(Request _) async => null;

    test('returns results for a signed-in POST', () async {
      final response = await handleSearchAddresses(
        _post({'query': 'stock'}),
        authenticate: signedIn,
        service: service(),
      );

      expect(response.statusCode, 200);
      expect(AddressSearchResponse.fromData(await _body(response)).results, [
        _stockholm,
      ]);
    });

    test('rejects other methods', () async {
      final response = await handleSearchAddresses(
        _post('', method: 'GET'),
        authenticate: signedIn,
        service: service(),
      );
      expect(response.statusCode, 405);
    });

    test('requires sign-in', () async {
      final response = await handleSearchAddresses(
        _post({'query': 'stock'}),
        authenticate: signedOut,
        service: service(),
      );
      expect(response.statusCode, 401);
    });

    test('rejects a missing or blank query without charging quota', () async {
      var charged = 0;
      for (final body in [
        <String, Object?>{},
        {'query': '  '},
        'not json',
      ]) {
        final response = await handleSearchAddresses(
          _post(body),
          authenticate: signedIn,
          service: service(consumeQuota: (_) async => charged++),
        );
        expect(response.statusCode, 400, reason: '$body');
      }
      expect(charged, 0);
    });

    test('maps the user limit to 429 and the global limit to 503', () async {
      for (final (reason, status) in [
        (QuotaDenialReason.userLimit, 429),
        (QuotaDenialReason.disabled, 429),
        (QuotaDenialReason.globalLimit, 503),
      ]) {
        final response = await handleSearchAddresses(
          _post({'query': 'stock'}),
          authenticate: signedIn,
          service: service(
            consumeQuota: (_) async => throw QuotaException(reason, 'denied'),
          ),
        );
        expect(response.statusCode, status, reason: reason.name);
        expect(await _body(response), {
          'error': 'denied',
          'reason': reason.name,
        });
      }
    });

    test('maps a provider failure to 502', () async {
      final response = await handleSearchAddresses(
        _post({'query': 'stock'}),
        authenticate: signedIn,
        service: service(
          search: (_) async => throw StateError('Geoapify returned 500'),
        ),
      );
      expect(response.statusCode, 502);
    });
  });
}

void quotaConsumerTests() {
  group('quotaServiceConsumer', () {
    test('charges the geocoding quota and seeds its config', () async {
      final store = InMemoryDocumentStore();
      final consume = quotaServiceConsumer(QuotaService(store: store));

      await consume('user-1');

      final config = await store.getData(
        QuotaService.configPath(geocodingQuotaType),
      );
      expect(config, isNotNull);
      expect(config!['globalLimit'], 3000);
    });

    test('denies once the user limit is used up', () async {
      final store = InMemoryDocumentStore();
      final consume = quotaServiceConsumer(QuotaService(store: store));

      for (var i = 0; i < geocodingDefaultConfig.defaultUserLimit; i++) {
        await consume('user-1');
      }
      expect(() => consume('user-1'), throwsA(isA<QuotaException>()));
      await consume('user-2');
    });
  });

  group('searchAddresses with the real QuotaService', () {
    late InMemoryDocumentStore store;
    late int geocoderCalls;
    late AddressSearchService service;

    String today() => QuotaService.periodKey(null, QuotaPeriod.daily);
    Future<Map<String, dynamic>?> userDoc(String uid) =>
        store.getData(QuotaService.userPath(uid, geocodingQuotaType, today()));
    Future<Map<String, dynamic>?> globalDoc() =>
        store.getData(QuotaService.globalPath(geocodingQuotaType, today()));

    Future<Response> searchAs(String uid, String query) {
      return handleSearchAddresses(
        _post({'query': query}),
        authenticate: (_) async => uid,
        service: service,
      );
    }

    setUp(() {
      store = InMemoryDocumentStore();
      geocoderCalls = 0;
      service = AddressSearchService(
        consumeQuota: quotaServiceConsumer(QuotaService(store: store)),
        search: (_) async {
          geocoderCalls++;
          return const [_stockholm];
        },
      );
    });

    test('a successful search increments the user and global counts', () async {
      expect((await searchAs('user-1', 'stock')).statusCode, 200);
      expect((await searchAs('user-1', 'stock')).statusCode, 200);
      expect((await searchAs('user-2', 'stock')).statusCode, 200);

      expect((await userDoc('user-1'))!['count'], 2);
      expect((await userDoc('user-2'))!['count'], 1);
      expect((await globalDoc())!['count'], 3);
      expect(geocoderCalls, 3);
    });

    test(
      'a search over the user limit is denied before Geoapify and is not counted',
      () async {
        final limit = geocodingDefaultConfig.defaultUserLimit;
        for (var i = 0; i < limit; i++) {
          await searchAs('user-1', 'stock');
        }
        expect(geocoderCalls, limit);

        final denied = await searchAs('user-1', 'stock');

        expect(denied.statusCode, 429);
        expect(geocoderCalls, limit);
        expect((await userDoc('user-1'))!['count'], limit);
        expect((await globalDoc())!['count'], limit);
      },
    );

    test(
      'a blank query and a signed-out request do not touch the quota',
      () async {
        expect((await searchAs('user-1', '  ')).statusCode, 400);
        final signedOut = await handleSearchAddresses(
          _post({'query': 'stock'}),
          authenticate: (_) async => null,
          service: service,
        );

        expect(signedOut.statusCode, 401);
        expect(await userDoc('user-1'), isNull);
        expect(await globalDoc(), isNull);
        expect(geocoderCalls, 0);
      },
    );

    test(
      'a provider failure still costs one unit, as Geoapify counts it too',
      () async {
        final failing = AddressSearchService(
          consumeQuota: quotaServiceConsumer(QuotaService(store: store)),
          search: (_) async => throw StateError('Geoapify returned 500'),
        );

        final response = await handleSearchAddresses(
          _post({'query': 'stock'}),
          authenticate: (_) async => 'user-1',
          service: failing,
        );

        expect(response.statusCode, 502);
        expect((await userDoc('user-1'))!['count'], 1);
      },
    );
  });
}
