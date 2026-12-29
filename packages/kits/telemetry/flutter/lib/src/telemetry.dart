import 'package:anyhoo_logging/anyhoo_logging.dart';
import 'package:anyhoo_telemetry/src/crash_reporting.dart';
import 'package:anyhoo_telemetry/src/sentry_service_impl.dart';
import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

/// Sets up Sentry, Crashlytics and Firebase Analytics the same way in every app.
///
/// The two steps happen at different times, because Sentry has to wrap the whole
/// app and Crashlytics and Analytics need Firebase to be initialized first:
///
/// 1. [runWithErrorReporting]: pass it to the shell as `AppShellSpec.runWithErrorReporting`.
///    It starts Sentry, which installs the error handlers and runs the app inside them.
/// 2. [attachFirebase]: call it once, right after `Firebase.initializeApp`.
///
/// Pass [sentryService] to `LoggingOptions.sentryService` so logs and package errors reach Sentry.
class Telemetry {
  const Telemetry({required this.sentryDsn, required this.environment, this.tracesSampleRate = 0.2});

  /// Reads `SENTRY_DSN`, which each flavor sets in `config/*.json` (`--dart-define-from-file`).
  /// An empty DSN turns Sentry off, as for fake data, the emulator and local runs.
  factory Telemetry.fromEnvironment({required String environment}) =>
      Telemetry(sentryDsn: const String.fromEnvironment('SENTRY_DSN'), environment: environment);

  final String sentryDsn;

  /// The flavor name, for example `prod` or `staging`. Shows up as the Sentry environment.
  final String environment;

  final double tracesSampleRate;

  bool get sentryEnabled => sentryDsn.isNotEmpty;

  /// Null when Sentry is off.
  SentryService? get sentryService => sentryEnabled ? const SentryServiceImpl() : null;

  /// Collect only from real builds talking to the real backend: no debug runs, no emulator.
  static bool collectionEnabled({required bool useEmulator}) => !kDebugMode && !useEmulator;

  /// Runs [appRunner] inside Sentry, or directly when there is no DSN.
  Future<void> runWithErrorReporting(Future<void> Function() appRunner) async {
    if (!sentryEnabled) {
      await appRunner();
      return;
    }
    await SentryFlutter.init((options) {
      options.dsn = sentryDsn;
      options.environment = environment;
      options.tracesSampleRate = tracesSampleRate;
    }, appRunner: appRunner);
  }

  /// Turns collection on or off for Firebase Analytics and Crashlytics, and adds
  /// Crashlytics to the error handlers Sentry installed. Call after `Firebase.initializeApp`.
  ///
  /// Nothing is collected from debug runs or the emulator, see [collectionEnabled].
  /// Crashlytics does not exist on web, Windows or Linux and is skipped there.
  Future<void> attachFirebase({required bool useEmulator}) async {
    final collect = collectionEnabled(useEmulator: useEmulator);
    await FirebaseAnalytics.instance.setAnalyticsCollectionEnabled(collect);
    if (!_crashlyticsSupported) return;
    await FirebaseCrashlytics.instance.setCrashlyticsCollectionEnabled(collect);
    if (collect) chainCrashReporter(FirebaseCrashReporter());
  }

  static bool get _crashlyticsSupported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS ||
          defaultTargetPlatform == TargetPlatform.macOS);
}
