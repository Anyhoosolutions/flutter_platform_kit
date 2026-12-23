# anyhoo_app_check

[Firebase App Check](https://firebase.google.com/docs/app-check) for Anyhoo apps. App Check makes Firebase services
reject requests that do not come from the real app, using Play Integrity (Android), App Attest or DeviceCheck (iOS,
macOS) and reCAPTCHA Enterprise (web). `QuotaService` limits what each user can spend, but nothing else stops a script
with a valid anonymous account from calling our functions directly.

It is its own package, not part of `anyhoo_firebase`, so apps that have not opted in do not get the native dependency
(and the iOS App Attest question).

> **Not tested on a device or against a real Firebase project.** The tests fake the plugin. App Attest needs a real
> iOS device (the simulator falls back to the debug provider or fails). Try it with enforcement **off** first.

## Using it

Add the package, then call it from `AppEnvironment.initializeInfrastructure`, right after `initializeFirebase`:

```dart
await initializeAppCheck(
  arguments: arguments,
  providers: kDebugMode || isDevFlavor
      ? const AppCheckProviders.debug()
      : const AppCheckProviders(webSiteKey: 'recaptcha-enterprise-site-key'),
);
```

- `initializeAppCheck` does nothing (returns `false`) with `useFakeData` and with the Firebase emulators, which do not
  enforce App Check. So no debug token is needed for local work.
- It **never throws**. App Check failing must not stop the app from starting. A failure is logged and reported
  through `SentryHelper`. In monitor mode a missing token is harmless. Once a service is enforced, its calls fail with
  `permission-denied` and the app's normal error handling shows it.
- Which flavors count as debug is the app's decision. The shell does not call this, so it stays free of the dependency.
- Defaults: Play Integrity, App Attest with DeviceCheck fallback, reCAPTCHA Enterprise. Override per platform with
  `AppCheckProviders(android: ..., apple: ...)`. Without a `webSiteKey` App Check is not activated on the web.
- `AppCheckProviders.debug(debugToken: ...)`: leave the token out to let the SDK generate one and print it in the log.
  Never commit a token; read it from a `--dart-define`.
- Using a second Firebase app (the emulator project id case)? Pass `platform: FirebaseAppCheckPlatform(app: app)`.

For HTTP requests to our own functions that are not callables (callables send the token themselves):

```dart
final response = await client.post(uri, headers: {...await appCheckHeaders(), 'content-type': 'application/json'});
```

`appCheckToken()` and `appCheckHeaders()` never throw; with no token the headers are empty.

## Setup the package cannot do for the app

- **iOS / macOS:** enable the App Attest capability in Xcode (adds the `com.apple.developer.devicecheck.appattest-environment`
  entitlement, `production` for release builds) and register the app under App Check in the Firebase console.
- **Android:** enable the Play Integrity API for the Google Cloud project, add the release SHA-256 fingerprints to the
  Firebase app, and register the app under App Check.
- **Web:** create a reCAPTCHA Enterprise key for the app's domains and pass it as `webSiteKey`. The web is the weakest
  platform, as reCAPTCHA can be scripted. It raises the cost of abuse; it does not stop it.
- **Debug tokens:** every developer's debug token has to be registered per Firebase project, in the console under
  App Check, Apps, Manage debug tokens. Run the app once, copy the token from the log (iOS and Android print it, the web
  prints it in the browser console), and register it.

## Rollout (this is where the feature hurts people)

App Check has a metrics-only mode. An app version without the SDK, or a user on a device without Play Integrity (some
custom ROMs), is rejected the moment enforcement is turned on. So, per app, in order:

1. Ship the app version that calls `initializeAppCheck`. Enforcement off.
2. Watch the App Check metrics in the console until nearly all traffic is verified.
3. Enforce one service at a time, cheapest to undo first: functions, then Storage, then Firestore.
4. Tie it to the app version handler in `anyhoo_functions_core` (`handleGetAppVersion`): do not enforce until the
   minimum supported version is one that has the SDK.

Check the current attestation quotas before the first large app turns it on (Play Integrity has a daily cap on the free
tier, App Attest has per-project limits).

## Server

- Callable functions and Firebase-enforced services (Firestore, Storage) are enforced in the console, or with
  `enforceAppCheck` on the callable. No code in the kit.
- Plain HTTP functions have to verify the `X-Firebase-AppCheck` header themselves, see `rejectUnlessAppCheck` in
  `anyhoo_functions_core`.
- Replay protection (`limitedUse` tokens that are consumed) is not supported. It is the option for the most expensive
  endpoints.
