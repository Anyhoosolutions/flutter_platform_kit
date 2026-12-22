import 'package:anyhoo_functions_core/anyhoo_functions_core.dart';
import 'package:anyhoo_quota_functions/anyhoo_quota_functions.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('QuotaService.periodKey', () {
    test('uses UTC year-month by default', () {
      expect(
        QuotaService.periodKey(DateTime.utc(2026, 11, 9, 23, 59)),
        '2026-11',
      );
      expect(QuotaService.periodKey(DateTime.utc(2026, 1, 1)), '2026-01');
    });

    test('uses UTC year-month-day for daily quotas', () {
      expect(
        QuotaService.periodKey(
          DateTime.utc(2026, 11, 9, 23, 59),
          QuotaPeriod.daily,
        ),
        '2026-11-09',
      );
    });

    test('converts local times to UTC first', () {
      final local = DateTime.utc(2026, 3, 31, 23, 30).toLocal();
      expect(QuotaService.periodKey(local, QuotaPeriod.daily), '2026-03-31');
    });
  });

  group('QuotaService.consume', () {
    const type = 'thing';
    const seed = QuotaConfig(type: type, globalLimit: 5, defaultUserLimit: 2);
    final now = DateTime.utc(2026, 11, 9, 12);
    late InMemoryDocumentStore store;
    late QuotaService service;

    setUp(() {
      store = InMemoryDocumentStore();
      service = QuotaService(store: store);
    });

    Future<QuotaConsumption> consume({
      String uid = 'u1',
      int amount = 1,
      bool enforceUserLimit = true,
      QuotaConfig? seedIfMissing = seed,
    }) => service.consume(
      type: type,
      uid: uid,
      amount: amount,
      now: now,
      seedIfMissing: seedIfMissing,
      enforceUserLimit: enforceUserLimit,
    );

    Future<void> expectDenied(
      Future<Object?> call,
      QuotaDenialReason reason,
    ) async {
      await expectLater(
        call,
        throwsA(
          isA<QuotaException>().having((e) => e.reason, 'reason', reason),
        ),
      );
    }

    test('seeds the config once, charges, and reports the counts', () async {
      final result = await consume();

      expect(result.type, type);
      expect(result.period, '2026-11');
      expect(result.userCount, 1);
      expect(result.userLimit, 2);
      expect(result.globalCount, 1);
      expect(result.globalLimit, 5);

      final config = store.documents['quotaConfig/thing']!;
      expect(config['globalLimit'], 5);
      expect(config['defaultUserLimit'], 2);
      expect(config['period'], 'monthly');
      expect(config['enabled'], true);
      expect(config['createdAt'], isA<String>());
    });

    test('writes the counters where the transactional version did', () async {
      await consume();

      expect(store.documents['quotaUser/u1_thing_2026-11'], {
        'uid': 'u1',
        'type': 'thing',
        'period': '2026-11',
        'count': 1,
        'updatedAt': now.toIso8601String(),
      });
      expect(store.documents['quotaGlobal/thing_2026-11'], {
        'type': 'thing',
        'period': '2026-11',
        'count': 1,
        'updatedAt': now.toIso8601String(),
      });
    });

    test('an existing config wins over the seed', () async {
      store.documents['quotaConfig/thing'] = {
        'type': type,
        'globalLimit': 100,
        'defaultUserLimit': 10,
        'period': 'monthly',
        'enabled': true,
      };

      final result = await consume();
      expect(result.globalLimit, 100);
      expect(result.userLimit, 10);
    });

    test('a missing config without a seed is a StateError', () async {
      await expectLater(consume(seedIfMissing: null), throwsStateError);
    });

    test('a daily config counts per day', () async {
      await consume(
        seedIfMissing: const QuotaConfig(
          type: type,
          globalLimit: 5,
          defaultUserLimit: 2,
          period: QuotaPeriod.daily,
        ),
      );
      expect(
        store.documents.containsKey('quotaUser/u1_thing_2026-11-09'),
        isTrue,
      );
    });

    test('denies a disabled type without counting', () async {
      store.documents['quotaConfig/thing'] = {
        'globalLimit': 5,
        'defaultUserLimit': 2,
        'period': 'monthly',
        'enabled': false,
      };

      await expectDenied(consume(), QuotaDenialReason.disabled);
      expect(
        store.documents.keys.where((k) => k.startsWith('quotaUser')),
        isEmpty,
      );
    });

    test('denies at the user limit and leaves the count alone', () async {
      await consume();
      await consume();

      await expectDenied(consume(), QuotaDenialReason.userLimit);
      expect(store.documents['quotaUser/u1_thing_2026-11']!['count'], 2);
      expect(store.documents['quotaGlobal/thing_2026-11']!['count'], 2);
    });

    test('another user is not affected by the first user limit', () async {
      await consume();
      await consume();

      final result = await consume(uid: 'u2');
      expect(result.userCount, 1);
      expect(result.globalCount, 3);
    });

    test('denies at the global limit', () async {
      await consume(uid: 'a', amount: 2);
      await consume(uid: 'b', amount: 2);

      await expectDenied(
        consume(uid: 'c', amount: 2),
        QuotaDenialReason.globalLimit,
      );
      expect(store.documents['quotaGlobal/thing_2026-11']!['count'], 4);
    });

    test('amount charges several units and must be at least 1', () async {
      final result = await consume(amount: 2);
      expect(result.userCount, 2);
      await expectLater(consume(amount: 0), throwsArgumentError);
      await expectDenied(consume(amount: 1), QuotaDenialReason.userLimit);
    });

    test('limitOverride replaces the default user limit and is kept', () async {
      store.documents['quotaUser/u1_thing_2026-11'] = {
        'count': 2,
        'limitOverride': 10,
      };

      final result = await consume();
      expect(result.userLimit, 10);
      expect(result.userCount, 3);
      expect(
        store.documents['quotaUser/u1_thing_2026-11']!['limitOverride'],
        10,
      );
    });

    test(
      'enforceUserLimit false skips the user limit but not the global one',
      () async {
        await consume(amount: 2);
        final result = await consume(enforceUserLimit: false);
        expect(result.userCount, 3);

        await consume(uid: 'u2', amount: 2);
        await expectDenied(
          consume(enforceUserLimit: false),
          QuotaDenialReason.globalLimit,
        );
      },
    );

    test('a new period starts from zero', () async {
      await consume();
      await consume();

      final result = await service.consume(
        type: type,
        uid: 'u1',
        seedIfMissing: seed,
        now: DateTime.utc(2026, 12, 1),
      );
      expect(result.period, '2026-12');
      expect(result.userCount, 1);
    });

    test(
      'losing the seeding race uses the config the other request wrote',
      () async {
        final racing = _RacingStore(store, {
          'type': type,
          'globalLimit': 100,
          'defaultUserLimit': 10,
          'period': 'monthly',
          'enabled': true,
        });
        final result = await QuotaService(
          store: racing,
        ).consume(type: type, uid: 'u1', seedIfMissing: seed, now: now);
        expect(result.globalLimit, 100);
      },
    );
  });
}

/// Simulates another request seeding the config between our read and our create.
class _RacingStore implements DocumentStore {
  _RacingStore(this._inner, this._winner);

  final InMemoryDocumentStore _inner;
  final Map<String, dynamic> _winner;

  @override
  Future<void> createDocument(String path, Map<String, dynamic> data) async {
    await _inner.setDocument(path, _winner);
    throw Exception('Document already exists: $path');
  }

  @override
  Future<Map<String, dynamic>?> getData(String path) => _inner.getData(path);

  @override
  Future<T> getDocument<T>(
    String path,
    T Function(Map<String, dynamic>) fromJson,
  ) => _inner.getDocument(path, fromJson);

  @override
  Future<void> setDocument(String path, Map<String, dynamic> data) =>
      _inner.setDocument(path, data);

  @override
  Future<void> updateDocument(String path, Map<String, dynamic> data) =>
      _inner.updateDocument(path, data);
}
