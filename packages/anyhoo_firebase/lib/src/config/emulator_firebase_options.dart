import 'package:anyhoo_firebase/src/config/web_auth_domain.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart' show defaultTargetPlatform, kIsWeb, TargetPlatform;

/// Options for the local Firebase emulator, for an app whose emulator project id is [projectId].
///
/// The `demo-` project id is not a real Google Cloud project. Auth, Firestore and Storage fail closed if they
/// are not connected to the emulator. Give each app its own id, such as `demo-myapp`, so emulator data from two
/// apps does not mix. Match the project the emulators are started with.
///
/// ```dart
/// const emulatorOptions = EmulatorFirebaseOptions('demo-myapp');
/// final options = emulatorOptions.currentPlatform;
/// ```
class EmulatorFirebaseOptions {
  const EmulatorFirebaseOptions(this.projectId);

  final String projectId;

  /// Format-only placeholder. Apple's Firebase SDK rejects keys that are not 39 characters starting with `A`,
  /// which crashes emulator startup on macOS and iOS. [projectId] is what keeps traffic off a real project.
  static const placeholderApiKey = 'AIzaSyDUMMYDUMMYDUMMYDUMMYDUMMYDUMMYDUM';

  FirebaseOptions get currentPlatform {
    if (kIsWeb) return web;
    return switch (defaultTargetPlatform) {
      TargetPlatform.android => android,
      TargetPlatform.iOS => ios,
      TargetPlatform.macOS => macos,
      TargetPlatform.windows => android,
      TargetPlatform.linux => throw UnsupportedError('EmulatorFirebaseOptions have not been configured for linux.'),
      _ => throw UnsupportedError('EmulatorFirebaseOptions are not supported for this platform.'),
    };
  }

  FirebaseOptions get web => FirebaseOptions(
    apiKey: placeholderApiKey,
    appId: '1:000000000000:web:0000000000000000000000',
    messagingSenderId: '000000000000',
    projectId: projectId,
    authDomain: '$projectId.firebaseapp.com',
    storageBucket: '$projectId.appspot.com',
  );

  FirebaseOptions get android => FirebaseOptions(
    apiKey: placeholderApiKey,
    appId: '1:000000000000:android:0000000000000000000000',
    messagingSenderId: '000000000000',
    projectId: projectId,
    storageBucket: '$projectId.appspot.com',
  );

  FirebaseOptions get ios => FirebaseOptions(
    apiKey: placeholderApiKey,
    appId: '1:000000000000:ios:0000000000000000000000',
    messagingSenderId: '000000000000',
    projectId: projectId,
    storageBucket: '$projectId.appspot.com',
    iosBundleId: 'com.anyhoosolutions.emulator',
  );

  FirebaseOptions get macos => ios;
}

/// Picks the [FirebaseOptions] for the active flavor.
///
/// The options are functions so only the one used is read: a generated `currentPlatform` throws on a platform the
/// app was not configured for, and the emulator run never needs the real ones.
///
/// - [useEmulator]: [emulator], for every flavor, as it is.
/// - [flavorName] is `staging` and [staging] is given: [staging].
/// - otherwise [prod].
///
/// On the web the `authDomain` of [staging] and [prod] is then set with [webAuthDomain], so Google sign-in works on
/// both `<project>.web.app` and `<project>.firebaseapp.com` without editing the generated `firebase_options.dart`.
/// [extraHosts] are custom domains that Firebase Hosting serves. [isWeb] and [host] default to `kIsWeb` and
/// `Uri.base.host`; pass them in tests.
FirebaseOptions resolveFirebaseOptions({
  required String flavorName,
  required bool useEmulator,
  required FirebaseOptions Function() emulator,
  required FirebaseOptions Function() prod,
  FirebaseOptions Function()? staging,
  Set<String> extraHosts = const {},
  bool? isWeb,
  String? host,
}) {
  if (useEmulator) return emulator();
  final options = flavorName == 'staging' && staging != null ? staging() : prod();
  if (!(isWeb ?? kIsWeb)) return options;
  return options.copyWith(
    authDomain: webAuthDomain(
      projectId: options.projectId,
      extraHosts: extraHosts,
      host: host,
      fallbackDomain: options.authDomain,
    ),
  );
}
