import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';

/// Where uncaught errors are sent besides Sentry. Crashlytics in the apps, a fake in tests.
abstract interface class CrashReporter {
  void recordFlutterError(FlutterErrorDetails details);

  void recordError(Object error, StackTrace stackTrace);
}

class FirebaseCrashReporter implements CrashReporter {
  FirebaseCrashReporter({FirebaseCrashlytics? crashlytics})
    : _crashlytics = crashlytics ?? FirebaseCrashlytics.instance;

  final FirebaseCrashlytics _crashlytics;

  @override
  void recordFlutterError(FlutterErrorDetails details) => _crashlytics.recordFlutterFatalError(details);

  @override
  void recordError(Object error, StackTrace stackTrace) => _crashlytics.recordError(error, stackTrace, fatal: true);
}

/// Sends every uncaught error to [reporter] as well as to whatever handled it before.
///
/// Sentry and Crashlytics both want `FlutterError.onError` and `PlatformDispatcher.onError`.
/// Calling this after Sentry started keeps both: Sentry's handlers still run, with
/// Crashlytics in front of them. Returns a function that puts the old handlers back.
VoidCallback chainCrashReporter(CrashReporter reporter) {
  final previousFlutterHandler = FlutterError.onError;
  FlutterError.onError = (details) {
    reporter.recordFlutterError(details);
    if (previousFlutterHandler != null) {
      previousFlutterHandler(details);
    } else {
      FlutterError.presentError(details);
    }
  };

  final previousPlatformHandler = PlatformDispatcher.instance.onError;
  PlatformDispatcher.instance.onError = (error, stackTrace) {
    reporter.recordError(error, stackTrace);
    // true means handled. When nothing handled it before, Crashlytics' report is all there is to do.
    return previousPlatformHandler?.call(error, stackTrace) ?? true;
  };

  return () {
    FlutterError.onError = previousFlutterHandler;
    PlatformDispatcher.instance.onError = previousPlatformHandler;
  };
}
