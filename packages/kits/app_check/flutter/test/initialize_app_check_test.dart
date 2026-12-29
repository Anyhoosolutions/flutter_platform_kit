import 'package:anyhoo_app_check/anyhoo_app_check.dart';
import 'package:anyhoo_core/anyhoo_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockAppCheckPlatform extends Mock implements AppCheckPlatform {}

void main() {
  late MockAppCheckPlatform platform;

  // Not on the emulators, as that is what an app in a real flavor runs with.
  const real = Arguments(useFirebaseEmulator: false);

  setUpAll(() {
    registerFallbackValue(const AndroidPlayIntegrityProvider());
    registerFallbackValue(const AppleDeviceCheckProvider());
  });

  setUp(() {
    platform = MockAppCheckPlatform();
    when(
      () => platform.activate(
        android: any(named: 'android'),
        apple: any(named: 'apple'),
        web: any(named: 'web'),
      ),
    ).thenAnswer((_) async {});
    when(() => platform.setTokenAutoRefreshEnabled(any())).thenAnswer((_) async {});
  });

  test('fake data does nothing', () async {
    final activated = await initializeAppCheck(
      arguments: const Arguments(useFakeData: true, useFirebaseEmulator: false),
      providers: const AppCheckProviders(),
      platform: platform,
    );

    expect(activated, isFalse);
    verifyZeroInteractions(platform);
  });

  test('the Firebase emulator does nothing', () async {
    final activated = await initializeAppCheck(
      arguments: const Arguments(useFirebaseEmulator: true),
      providers: const AppCheckProviders(),
      platform: platform,
    );

    expect(activated, isFalse);
    verifyZeroInteractions(platform);
  });

  test('activates with the default providers and turns on token refresh', () async {
    final activated = await initializeAppCheck(
      arguments: real,
      providers: const AppCheckProviders(webSiteKey: 'site-key'),
      platform: platform,
    );

    expect(activated, isTrue);
    final captured = verify(
      () => platform.activate(
        android: captureAny(named: 'android'),
        apple: captureAny(named: 'apple'),
        web: captureAny(named: 'web'),
      ),
    ).captured;
    expect(captured[0], isA<AndroidPlayIntegrityProvider>());
    expect(captured[1], isA<AppleAppAttestWithDeviceCheckFallbackProvider>());
    expect(captured[2], isA<ReCaptchaEnterpriseProvider>());
    expect((captured[2] as ReCaptchaEnterpriseProvider).siteKey, 'site-key');
    verify(() => platform.setTokenAutoRefreshEnabled(true)).called(1);
  });

  test('the debug flag selects the debug providers on every platform', () async {
    await initializeAppCheck(arguments: real, providers: const AppCheckProviders.debug(), platform: platform);

    final captured = verify(
      () => platform.activate(
        android: captureAny(named: 'android'),
        apple: captureAny(named: 'apple'),
        web: captureAny(named: 'web'),
      ),
    ).captured;
    expect(captured[0], isA<AndroidDebugProvider>());
    expect(captured[1], isA<AppleDebugProvider>());
    expect(captured[2], isA<WebDebugProvider>());
  });

  test('a debug token reaches all three debug providers', () {
    const providers = AppCheckProviders.debug(debugToken: 'tok');

    expect((providers.androidProvider as AndroidDebugProvider).debugToken, 'tok');
    expect((providers.appleProvider as AppleDebugProvider).debugToken, 'tok');
    expect((providers.webProvider! as WebDebugProvider).debugToken, 'tok');
  });

  test('without a web site key the web is not activated', () async {
    await initializeAppCheck(arguments: real, providers: const AppCheckProviders(), platform: platform);

    verify(
      () => platform.activate(
        android: any(named: 'android'),
        apple: any(named: 'apple'),
        web: null,
      ),
    ).called(1);
    expect(const AppCheckProviders(webSiteKey: '').webProvider, isNull);
  });

  test('a throwing activation is caught, so app start goes on', () async {
    when(
      () => platform.activate(
        android: any(named: 'android'),
        apple: any(named: 'apple'),
        web: any(named: 'web'),
      ),
    ).thenThrow(Exception('no play services'));

    final activated = await initializeAppCheck(
      arguments: real,
      providers: const AppCheckProviders(),
      platform: platform,
    );

    expect(activated, isFalse);
    verifyNever(() => platform.setTokenAutoRefreshEnabled(any()));
  });

  test('a throwing token refresh setting is caught too', () async {
    when(() => platform.setTokenAutoRefreshEnabled(any())).thenThrow(Exception('boom'));

    expect(
      await initializeAppCheck(arguments: real, providers: const AppCheckProviders(), platform: platform),
      isFalse,
    );
  });

  test('provider defaults per platform', () {
    const providers = AppCheckProviders();

    expect(providers.androidProvider, isA<AndroidPlayIntegrityProvider>());
    expect(providers.appleProvider, isA<AppleAppAttestWithDeviceCheckFallbackProvider>());
    expect(providers.webProvider, isNull);
  });

  test('providers can be overridden per platform', () {
    const providers = AppCheckProviders(apple: AppleDeviceCheckProvider());

    expect(providers.appleProvider, isA<AppleDeviceCheckProvider>());
  });
}
