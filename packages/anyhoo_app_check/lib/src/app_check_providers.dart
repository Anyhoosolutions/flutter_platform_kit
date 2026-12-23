import 'package:firebase_app_check/firebase_app_check.dart';

/// Which App Check provider each platform uses.
///
/// The defaults are what Firebase recommends: Play Integrity on Android, App Attest with DeviceCheck as the fallback
/// on iOS and macOS, and reCAPTCHA Enterprise on the web. The web site key belongs to the app, so it is passed in,
/// and without it App Check is not activated on the web.
class AppCheckProviders {
  const AppCheckProviders({
    this.android = const AndroidPlayIntegrityProvider(),
    this.apple = const AppleAppAttestWithDeviceCheckFallbackProvider(),
    this.webSiteKey,
  }) : _debugToken = null,
       _debug = false;

  /// The debug provider on every platform, for debug builds and the dev and staging flavors.
  ///
  /// [debugToken] is a token already registered in the Firebase console. Leave it null to let the SDK generate one
  /// and print it in the log, which is what most developers want. Never commit one: read it from a `--dart-define`.
  const AppCheckProviders.debug({this._debugToken})
    : android = const AndroidDebugProvider(),
      apple = const AppleDebugProvider(),
      webSiteKey = null,
      _debug = true;

  final AndroidAppCheckProvider android;
  final AppleAppCheckProvider apple;

  /// The reCAPTCHA Enterprise site key for the web, or null.
  final String? webSiteKey;

  final String? _debugToken;
  final bool _debug;

  /// What to activate on Android, the debug provider carrying the debug token if there is one.
  AndroidAppCheckProvider get androidProvider =>
      _debug && _debugToken != null ? AndroidDebugProvider(debugToken: _debugToken) : android;

  /// What to activate on iOS and macOS, the debug provider carrying the debug token if there is one.
  AppleAppCheckProvider get appleProvider =>
      _debug && _debugToken != null ? AppleDebugProvider(debugToken: _debugToken) : apple;

  /// What to activate on the web, or null when App Check should not be activated there.
  WebProvider? get webProvider {
    if (_debug) return WebDebugProvider(debugToken: _debugToken);
    final key = webSiteKey;
    if (key == null || key.isEmpty) return null;
    return ReCaptchaEnterpriseProvider(key);
  }
}
