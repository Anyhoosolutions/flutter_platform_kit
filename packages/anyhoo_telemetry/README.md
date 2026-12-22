# anyhoo_telemetry

Error reporting and analytics, set up the same way in every app:

- **Sentry**: errors, logs from `anyhoo_logging`, and performance. The main error tool.
- **Crashlytics**: native crashes that Sentry can miss. Added alongside Sentry, so every error is reported to both.
- **Firebase Analytics**: behind an `AnalyticsService` interface, with a no-op version for fake data, tests and goldens.

This replaces the per-app copies of `analytics_service.dart` and `firebase_analytics_service.dart` and the Sentry
code in each `bootstrap.dart`.

## Using it

```dart
// 1. Build it from the flavor. SENTRY_DSN comes from config/*.json; empty turns Sentry off.
final telemetry = Telemetry.fromEnvironment(environment: flavorProfile.name);

// 2. Hand it to the shell (anyhoo_app_shell) and to logging.
AppShellSpec(
  runWithErrorReporting: telemetry.runWithErrorReporting, // starts Sentry around the whole app
  logging: LoggingOptions(sentryService: telemetry.sentryService),
  // ...
);

// 3. In initializeInfrastructure, right after Firebase.initializeApp:
await telemetry.attachFirebase(useEmulator: arguments.shouldUseFirebaseEmulator());

// 4. Provide analytics to the features. Fake data and tests use NoopAnalyticsService.
final AnalyticsService analytics = FirebaseAnalyticsService(); // or const NoopAnalyticsService()
```

Two steps are needed because Sentry has to wrap the whole app while Crashlytics and Analytics need Firebase to
exist first.

## Running Sentry and Crashlytics together

Both want `FlutterError.onError` and `PlatformDispatcher.onError`. `attachFirebase` runs after Sentry has started
and puts Crashlytics in front of Sentry's handlers (`chainCrashReporter`), so both receive every uncaught error.
Expect each crash to appear in both dashboards.

## When nothing is collected

`Telemetry.collectionEnabled` is false for debug builds and for the Firebase emulator, so Analytics and Crashlytics
collect nothing there. Sentry is controlled by the DSN alone. Crashlytics is skipped on web, Windows and Linux, where
it does not exist.

## Not tested

`SentryFlutter.init` and the Firebase calls need a real platform, so they are not unit tested. The handler chaining,
the no-DSN path and the no-op analytics are.
