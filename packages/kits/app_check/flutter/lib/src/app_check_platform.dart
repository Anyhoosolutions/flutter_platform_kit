import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';

/// The three `FirebaseAppCheck` methods this package uses (`activate`, `setTokenAutoRefreshEnabled`, `getToken`).
/// Code calls this interface instead of the plugin, so tests can swap in a fake.
abstract interface class AppCheckPlatform {
  /// Activates App Check. The plugin uses the provider of the platform it runs on.
  Future<void> activate({
    required AndroidAppCheckProvider android,
    required AppleAppCheckProvider apple,
    WebProvider? web,
  });

  Future<void> setTokenAutoRefreshEnabled(bool enabled);

  /// The current App Check token, or null when there is none.
  Future<String?> getToken();
}

/// The real thing, backed by `FirebaseAppCheck`.
///
/// Pass [app] when the app uses a second Firebase app (the emulator project id case in `FirebaseInitializer`).
class FirebaseAppCheckPlatform implements AppCheckPlatform {
  FirebaseAppCheckPlatform({this._app});

  final FirebaseApp? _app;

  FirebaseAppCheck get _instance => _app == null ? FirebaseAppCheck.instance : FirebaseAppCheck.instanceFor(app: _app);

  @override
  Future<void> activate({
    required AndroidAppCheckProvider android,
    required AppleAppCheckProvider apple,
    WebProvider? web,
  }) => _instance.activate(providerAndroid: android, providerApple: apple, providerWeb: web);

  @override
  Future<void> setTokenAutoRefreshEnabled(bool enabled) => _instance.setTokenAutoRefreshEnabled(enabled);

  @override
  Future<String?> getToken() => _instance.getToken();
}
