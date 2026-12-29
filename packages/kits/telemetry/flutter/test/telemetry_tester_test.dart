import 'package:anyhoo_telemetry/anyhoo_telemetry.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _RecordingAnalytics implements AnalyticsService {
  final events = <(String, Map<String, Object>?)>[];

  @override
  Future<void> logEvent(String name, {Map<String, Object>? parameters}) async => events.add((name, parameters));

  @override
  Future<void> logScreenView(String screenName) async {}

  @override
  Future<void> setUserId(String? userId) async {}
}

class _Harness {
  _Harness({bool collecting = true, bool crashlytics = true}) {
    tester = TelemetryTester(
      analytics: analytics,
      collecting: collecting,
      crashlyticsSupported: crashlytics,
      sendToSentry: (error, _) async => sentry.add(error),
      recordNonFatal: (error, _) async => nonFatal.add(error),
      forceCrash: () => crashes++,
    );
  }

  final analytics = _RecordingAnalytics();
  final sentry = <Object>[];
  final nonFatal = <Object>[];
  var crashes = 0;
  late final TelemetryTester tester;
}

const _strings = TelemetryDebugStrings(
  title: 'Telemetry',
  sendEvent: 'Send test event',
  sendError: 'Send test error',
  forceCrash: 'Force crash',
  sent: 'Sent',
  notCollecting: 'Nothing is collected in this build',
  crashConfirmTitle: 'Crash the app?',
  crashConfirmBody: 'The app closes.',
  crashConfirm: 'Crash',
  cancel: 'Cancel',
);

Future<void> _pump(WidgetTester tester, _Harness harness) => tester.pumpWidget(
  MaterialApp(
    home: Scaffold(
      body: TelemetryDebugSection(tester: harness.tester, strings: _strings),
    ),
  ),
);

void main() {
  group('TelemetryTester', () {
    test('the test event is named so it can be filtered', () async {
      final harness = _Harness();

      await harness.tester.sendTestEvent();

      expect(harness.analytics.events.single.$1, 'debug_test');
    });

    test('the test error goes to Sentry and to Crashlytics as non-fatal', () async {
      final harness = _Harness();

      await harness.tester.sendTestError();

      expect(harness.sentry.single, isA<TelemetryTestError>());
      expect(harness.nonFatal.single, isA<TelemetryTestError>());
      expect(harness.crashes, 0);
    });

    test('the test error skips Crashlytics where it does not exist', () async {
      final harness = _Harness(crashlytics: false);

      await harness.tester.sendTestError();

      expect(harness.sentry, hasLength(1));
      expect(harness.nonFatal, isEmpty);
    });
  });

  group('TelemetryDebugSection', () {
    testWidgets('sending an event shows that it was sent', (tester) async {
      final harness = _Harness();
      await _pump(tester, harness);
      expect(find.byKey(const Key('telemetry-sent')), findsNothing);

      await tester.tap(find.byKey(const Key('telemetry-send-event')));
      await tester.pump();

      expect(harness.analytics.events, hasLength(1));
      expect(find.byKey(const Key('telemetry-sent')), findsOneWidget);
    });

    testWidgets('says nothing is collected when the build does not collect', (tester) async {
      await _pump(tester, _Harness(collecting: false));

      expect(find.byKey(const Key('telemetry-not-collecting')), findsOneWidget);
    });

    testWidgets('the forced crash only happens after confirming', (tester) async {
      final harness = _Harness();
      await _pump(tester, harness);

      await tester.tap(find.byKey(const Key('telemetry-force-crash')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(harness.crashes, 0);

      await tester.tap(find.byKey(const Key('telemetry-force-crash')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('telemetry-crash-confirm')));
      await tester.pumpAndSettle();
      expect(harness.crashes, 1);
    });

    testWidgets('no crash button where Crashlytics does not exist', (tester) async {
      await _pump(tester, _Harness(crashlytics: false));

      expect(find.byKey(const Key('telemetry-force-crash')), findsNothing);
    });
  });
}
