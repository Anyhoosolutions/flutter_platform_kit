import 'package:anyhoo_firebase/anyhoo_firebase.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

FirebaseOptions _options(String id) => FirebaseOptions(apiKey: 'k', appId: 'a', messagingSenderId: 's', projectId: id);

void main() {
  const emulator = EmulatorFirebaseOptions('demo-myapp');

  group('EmulatorFirebaseOptions', () {
    test('uses the project id of the app everywhere', () {
      for (final o in [emulator.web, emulator.android, emulator.ios, emulator.macos]) {
        expect(o.projectId, 'demo-myapp');
        expect(o.storageBucket, 'demo-myapp.appspot.com');
        expect(o.apiKey, EmulatorFirebaseOptions.placeholderApiKey);
      }
      expect(emulator.web.authDomain, 'demo-myapp.firebaseapp.com');
      expect(emulator.ios.iosBundleId, 'com.anyhoosolutions.emulator');
    });

    test('the placeholder key has the format Apple requires', () {
      expect(EmulatorFirebaseOptions.placeholderApiKey, hasLength(39));
      expect(EmulatorFirebaseOptions.placeholderApiKey, startsWith('A'));
    });

    test('two apps get different project ids', () {
      expect(const EmulatorFirebaseOptions('demo-other').android.projectId, 'demo-other');
    });

    test('picks the options of the platform', () {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      expect(emulator.currentPlatform.appId, emulator.android.appId);
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      expect(emulator.currentPlatform.appId, emulator.ios.appId);
      debugDefaultTargetPlatformOverride = TargetPlatform.linux;
      expect(() => emulator.currentPlatform, throwsUnsupportedError);
      debugDefaultTargetPlatformOverride = null;
    });
  });

  group('resolveFirebaseOptions', () {
    FirebaseOptions resolve(String flavor, {required bool useEmulator, bool withStaging = true}) =>
        resolveFirebaseOptions(
          flavorName: flavor,
          useEmulator: useEmulator,
          emulator: () => _options('emulator'),
          prod: () => _options('prod'),
          staging: withStaging ? () => _options('staging') : null,
        );

    test('the emulator wins for every flavor', () {
      expect(resolve('prod', useEmulator: true).projectId, 'emulator');
      expect(resolve('staging', useEmulator: true).projectId, 'emulator');
    });

    test('staging uses the staging options', () {
      expect(resolve('staging', useEmulator: false).projectId, 'staging');
    });

    test('prod and unknown flavors use the prod options', () {
      expect(resolve('prod', useEmulator: false).projectId, 'prod');
      expect(resolve('other', useEmulator: false).projectId, 'prod');
    });

    test('staging falls back to prod when the app has no staging options', () {
      expect(resolve('staging', useEmulator: false, withStaging: false).projectId, 'prod');
    });

    test('only the used options are read', () {
      final options = resolveFirebaseOptions(
        flavorName: 'prod',
        useEmulator: true,
        emulator: () => _options('emulator'),
        prod: () => throw StateError('not configured'),
      );
      expect(options.projectId, 'emulator');
    });
  });
}
