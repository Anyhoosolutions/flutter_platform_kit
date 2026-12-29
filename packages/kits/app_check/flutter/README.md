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

## Setup in the Firebase console and the stores

Do this per Firebase project (dev, staging, prod), starting with the one you test in. The package cannot do any of it.
Official docs: [App Check overview](https://firebase.google.com/docs/app-check),
[Flutter setup](https://firebase.google.com/docs/app-check/flutter/default-providers),
[debug provider](https://firebase.google.com/docs/app-check/flutter/debug-provider),
[enabling enforcement](https://firebase.google.com/docs/app-check/enable-enforcement). Menu names change now and then.

### 1. Register each app (this does not enforce anything)

1. Open the [Firebase console](https://console.firebase.google.com/), pick the project, then **Build → App Check**
   (direct link: <https://console.firebase.google.com/project/_/appcheck>, it asks which project).
2. Open the **Apps** tab. Every app of the project is listed. Click one and pick its provider:
   - **Android, Play Integrity:**
     1. Enable the [Play Integrity API](https://console.cloud.google.com/apis/library/playintegrity.googleapis.com) in
        Google Cloud for the same project.
     2. Add the **release** SHA-256 fingerprints (the upload key, and the app signing key from the Play Console under
        *Test and release → App integrity*) in the Firebase console under *Project settings → Your apps*.
        A debug build has a different fingerprint and fails Play Integrity, which is what the debug token below is for.
   - **iOS and macOS, App Attest** (DeviceCheck is the fallback): in Xcode add the *App Attest* capability to the
     target (this sets the `com.apple.developer.devicecheck.appattest-environment` entitlement, `production` for
     release builds). See Apple's [App Attest](https://developer.apple.com/documentation/devicecheck/establishing-your-app-s-integrity)
     docs. It needs a real device.
   - **Web, reCAPTCHA Enterprise:** create a key for the app's domains in
     [reCAPTCHA Enterprise](https://console.cloud.google.com/security/recaptcha) (type *website*, list the domains
     including `localhost` for testing), paste the key into the web provider settings in the Firebase console, and
     pass the same key as `AppCheckProviders(webSiteKey: ...)`. The web is the weakest platform, as reCAPTCHA can be
     scripted. It raises the cost of abuse; it does not stop it.
3. Save. Leave enforcement off.
4. Optional: in the provider's settings you can change the token lifetime (30 minutes to 7 days). Shorter is safer but
   uses more attestation quota.

### 2. Register debug tokens (for debug builds and the dev and staging flavors)

Every developer's debug token has to be registered, per Firebase project.

1. Run the app with `AppCheckProviders.debug()` and **not** on the emulators (debug builds default to the emulators,
   where `initializeAppCheck` does nothing, so pass `useFirebaseEmulator: false`).
2. Copy the debug token from the log (iOS and Android print it, the web prints it in the browser console).
3. In the Firebase console, **App Check → Apps**, open the app's menu (⋮) → **Manage debug tokens → Add debug token**.
   Paste it and name it (for example "Andreas laptop").
4. Restart the app. Never commit a token; to reuse one, read it from a `--dart-define` and pass it to
   `AppCheckProviders.debug(debugToken: ...)`.

### 3. Watch the metrics

In **App Check → APIs**, open each service (Cloud Firestore, Cloud Storage, Authentication, Cloud Functions). The
metrics split requests into verified, outdated client (an old app version without the SDK) and unverified.

### 4. Enforce, one service at a time

In **App Check → APIs**, click the service, then **Enforce**, and confirm. Cheapest to undo first: Cloud Functions, then
Storage, then Firestore. Watch the error rate before the next one. **Unenforce** on the same page undoes it. Enforcing
Authentication blocks sign-in (anonymous too) for every client without a valid token, so leave it for last or never.

## Seeing it fail, then work

Do this in a **dev or staging project**, never prod: enforcing Firestore in prod locks out every user on an older build.

1. Register the app (step 1). In **App Check → APIs → Cloud Firestore**, click **Enforce**.
2. Run a debug build with `AppCheckProviders.debug()` against that project (not the emulators) **before** registering
   its token. Reading Firestore fails with `permission-denied` (*Missing or insufficient permissions*): the debug
   provider produces a token, but Firebase does not know it yet. Copy it from the log.
3. Register the token (step 2) and restart. The same read now works.
4. An old release build, one without this package, never sends a token. It fails the same way, and the metrics count
   it as unverified before enforcement. That is exactly the lockout the rollout order below avoids.
5. A debug build with the default `AppCheckProviders()` (Play Integrity or App Attest) fails too, as the store
   attestation does not accept a debug build. Use `.debug()` for those.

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

- Firebase-enforced services (Firestore, Storage) are enforced in the console, see step 4. No code in the kit.
- **Callable functions** in Dart (`firebase_functions`): set `enforceAppCheck` in the options of the callable. It is
  checked in code, not by the console switch, and a request with a missing or invalid token is rejected with
  `unauthenticated` before your handler runs. Callables from `cloud_functions` send the token automatically.

  ```dart
  firebase.https.onCall(
    name: 'geocode',
    options: const CallableOptions(enforceAppCheck: EnforceAppCheck(true)),
    (request, response) async {
      // request.app is the verified App Check data (the app id) when there was a token.
      return CallableResult({'ok': true});
    },
  );
  ```

  Roll it out the same way as the console: first without it, check that callers send tokens (`request.app` is null
  without one), then turn it on. A TypeScript function does the same with `onCall({enforceAppCheck: true}, ...)`.
- **Plain HTTP functions** (`onRequest`) have to verify the `X-Firebase-AppCheck` header themselves, see
  `rejectUnlessAppCheck` in `anyhoo_functions_core`, and the client sends it with `appCheckHeaders()`.
- Replay protection (limited-use tokens that are consumed, `consumeAppCheckToken` on the callable) is not supported
  here. It is the option for the most expensive endpoints.
