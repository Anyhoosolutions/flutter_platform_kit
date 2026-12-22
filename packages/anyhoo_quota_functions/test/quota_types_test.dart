import 'package:anyhoo_quota_functions/anyhoo_quota_functions.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const geocoding = QuotaConfig(
    type: 'geocoding',
    globalLimit: 3000,
    defaultUserLimit: 100,
    period: QuotaPeriod.daily,
  );

  group('QuotaConfig', () {
    test('defaults to monthly and enabled', () {
      const config = QuotaConfig(
        type: 't',
        globalLimit: 1,
        defaultUserLimit: 1,
      );
      expect(config.period, QuotaPeriod.monthly);
      expect(config.enabled, isTrue);
    });

    test('fromJson fills defaults for missing limits', () {
      final config = QuotaConfig.fromJson('shareParseAi', {
        'period': 'monthly',
      });
      expect(config.type, 'shareParseAi');
      expect(config.globalLimit, 0);
      expect(config.defaultUserLimit, 0);
      expect(config.period, QuotaPeriod.monthly);
      expect(config.enabled, isTrue);
    });

    test('fromJson throws for a missing or unknown period', () {
      for (final period in [null, 'weekly', 'Daily', 1]) {
        expect(
          () => QuotaConfig.fromJson('shareParseAi', {'period': period}),
          throwsArgumentError,
          reason: '$period',
        );
      }
    });

    test('fromJson reads the legacy monthly keys', () {
      final config = QuotaConfig.fromJson('shareParseAi', {
        'monthlyLimitGlobal': 1000,
        'defaultUserMonthlyLimit': 50,
        'period': 'monthly',
      });
      expect(config.globalLimit, 1000);
      expect(config.defaultUserLimit, 50);
      expect(config.period, QuotaPeriod.monthly);
    });

    test('toJson round-trips the seed shape', () {
      final json = geocoding.toJson();
      expect(json['period'], 'daily');
      final parsed = QuotaConfig.fromJson(
        'geocoding',
        Map<String, dynamic>.from(json),
      );
      expect(parsed.globalLimit, 3000);
      expect(parsed.defaultUserLimit, 100);
      expect(parsed.period, QuotaPeriod.daily);
      expect(parsed.enabled, isTrue);
    });
  });

  group('QuotaPeriod.keyFor', () {
    test('uses UTC year-month for monthly and year-month-day for daily', () {
      final at = DateTime.utc(2026, 11, 9, 23, 59);
      expect(QuotaPeriod.monthly.keyFor(at), '2026-11');
      expect(QuotaPeriod.daily.keyFor(at), '2026-11-09');
    });
  });
}
