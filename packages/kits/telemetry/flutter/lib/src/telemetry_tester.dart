import 'package:anyhoo_telemetry/src/analytics_service.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

/// The error the "send test error" button reports. Easy to find and filter in Sentry and Crashlytics.
class TelemetryTestError extends Error {
  TelemetryTestError(this.message);

  final String message;

  @override
  String toString() => 'TelemetryTestError: $message';
}

/// Sends clearly marked test data to Analytics, Sentry and Crashlytics, to check that each is wired up in a build.
///
/// Everything sent is named `debug_test` or `TelemetryTestError`, so it can be filtered out of the dashboards.
/// Pass [collecting] from `Telemetry.collectionEnabled`: when false (debug runs, the emulator) nothing leaves the
/// device, and the debug section says so.
class TelemetryTester {
  TelemetryTester({
    required this.analytics,
    required this.collecting,
    Future<void> Function(Object error, StackTrace stackTrace)? sendToSentry,
    Future<void> Function(Object error, StackTrace stackTrace)? recordNonFatal,
    void Function()? forceCrash,
    bool? crashlyticsSupported,
  }) : _sendToSentry = sendToSentry ?? _defaultSentry,
       _recordNonFatal = recordNonFatal ?? _defaultNonFatal,
       _forceCrash = forceCrash ?? _defaultCrash,
       crashlyticsSupported = crashlyticsSupported ?? _platformSupportsCrashlytics;

  final AnalyticsService analytics;

  /// False when the build does not collect, see `Telemetry.collectionEnabled`.
  final bool collecting;

  /// False on web, Windows and Linux, where Crashlytics does not exist.
  final bool crashlyticsSupported;

  final Future<void> Function(Object error, StackTrace stackTrace) _sendToSentry;
  final Future<void> Function(Object error, StackTrace stackTrace) _recordNonFatal;
  final void Function() _forceCrash;

  static const eventName = 'debug_test';

  Future<void> sendTestEvent() => analytics.logEvent(eventName, parameters: {'source': 'debug_page'});

  /// A handled error to Sentry and, where it exists, Crashlytics as non-fatal. The app keeps running.
  Future<void> sendTestError() async {
    final error = TelemetryTestError('Test error from the debug page');
    final stackTrace = StackTrace.current;
    await _sendToSentry(error, stackTrace);
    if (crashlyticsSupported) {
      await _recordNonFatal(error, stackTrace);
    }
  }

  /// Crashes the app for real. Crashlytics shows it after the next launch. Callers must confirm first.
  void forceCrash() => _forceCrash();

  static bool get _platformSupportsCrashlytics =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.macOS);

  static Future<void> _defaultSentry(Object error, StackTrace stackTrace) async {
    await Sentry.captureException(error, stackTrace: stackTrace);
  }

  static Future<void> _defaultNonFatal(Object error, StackTrace stackTrace) =>
      FirebaseCrashlytics.instance.recordError(error, stackTrace, fatal: false);

  static void _defaultCrash() => FirebaseCrashlytics.instance.crash();
}
