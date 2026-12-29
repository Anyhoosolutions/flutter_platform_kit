import 'package:anyhoo_telemetry/anyhoo_telemetry.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Telemetry without a DSN', () {
    const telemetry = Telemetry(sentryDsn: '', environment: 'test');

    test('is off, with no Sentry service', () {
      expect(telemetry.sentryEnabled, isFalse);
      expect(telemetry.sentryService, isNull);
    });

    test('runs the app directly', () async {
      var runs = 0;

      await telemetry.runWithErrorReporting(() async => runs++);

      expect(runs, 1);
    });

    test('lets errors from the app through', () {
      expect(telemetry.runWithErrorReporting(() async => throw StateError('app failed')), throwsStateError);
    });
  });

  test('with a DSN, it is on and has a Sentry service', () {
    const telemetry = Telemetry(sentryDsn: 'https://key@example.ingest.sentry.io/1', environment: 'prod');

    expect(telemetry.sentryEnabled, isTrue);
    expect(telemetry.sentryService, isA<SentryServiceImpl>());
  });

  test('collects nothing from the emulator', () {
    expect(Telemetry.collectionEnabled(useEmulator: true), isFalse);
  });

  test('collects nothing in debug builds, which tests are', () {
    expect(Telemetry.collectionEnabled(useEmulator: false), isFalse);
  });

  test('NoopAnalyticsService accepts everything', () async {
    const analytics = NoopAnalyticsService();

    await analytics.logEvent('opened', parameters: {'n': 1});
    await analytics.logScreenView('home');
    await analytics.setUserId(null);
  });
}
