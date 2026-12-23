import 'package:anyhoo_core/anyhoo_core.dart';
import 'package:anyhoo_logging/anyhoo_logging.dart';
import 'package:logging/logging.dart';

import 'app_check_platform.dart';
import 'app_check_providers.dart';

final _log = Logger('AppCheck');

/// Turns on Firebase App Check. Call it from `AppEnvironment.initializeInfrastructure` right after
/// `initializeFirebase`, as only apps that call it depend on `firebase_app_check`.
///
/// ```dart
/// await initializeAppCheck(
///   arguments: arguments,
///   providers: debugBuild ? const AppCheckProviders.debug() : const AppCheckProviders(webSiteKey: kRecaptchaKey),
/// );
/// ```
///
/// It does nothing, and returns false, with fake data and with the Firebase emulators (they do not enforce App
/// Check). It never throws, as App Check failing must not stop the app from starting: in monitor mode a missing
/// token is harmless, and once a service is enforced its requests fail with `permission-denied`. A failure is logged
/// and reported. Returns true when App Check was activated.
///
/// [platform] is for tests; the default talks to `FirebaseAppCheck`. Use `FirebaseAppCheckPlatform(app: ...)` if
/// the app uses a second Firebase app.
Future<bool> initializeAppCheck({
  required Arguments arguments,
  required AppCheckProviders providers,
  AppCheckPlatform? platform,
}) async {
  if (arguments.useFakeData) {
    _log.info('Using fake data, skipping App Check');
    return false;
  }
  if (arguments.shouldUseFirebaseEmulator()) {
    _log.info('Using the Firebase emulators, skipping App Check');
    return false;
  }
  final appCheck = platform ?? FirebaseAppCheckPlatform();
  try {
    await appCheck.activate(
      android: providers.androidProvider,
      apple: providers.appleProvider,
      web: providers.webProvider,
    );
    await appCheck.setTokenAutoRefreshEnabled(true);
    _log.info('App Check activated');
    return true;
  } catch (e, stackTrace) {
    _log.severe('App Check could not be activated: $e', e, stackTrace);
    SentryHelper.captureException(e, stackTrace: stackTrace);
    return false;
  }
}
