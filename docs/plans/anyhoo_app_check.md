# Plan: `anyhoo_app_check` (Firebase App Check)

## Why

App Check makes Firebase services (Firestore, Storage, Auth, Cloud Functions) reject requests that do not come from
the real app, using Play Integrity (Android), App Attest or DeviceCheck (iOS) and reCAPTCHA (web). Our apps call
metered upstream APIs through functions (geocoding, AI, weather), and `QuotaService` limits per user, but nothing
stops a script with a valid anonymous account from calling the functions directly.

State on 2026-12-22 (read-only check of the six apps and hazardplay, anyhootrivia, anyhoonotes):

- No app depends on `firebase_app_check`. Only mention: `glimpseandnudge/docs/implementation/briefing-data.md` says
  "if it ever happens, add App Check".
- `docs/plans/app_shell_additions.md` §2 says the Firebase init should cover "App Check if present". It is present
  nowhere, so this is a **new feature**, not a copy-move. The "behaviour must not change" rule does not apply; the
  rule that does apply is that **adopting the package must not lock anyone out** (see Rollout).

## Design

A Flutter package `packages/anyhoo_app_check`, depending on `firebase_app_check`, `firebase_core`, `anyhoo_core`
(for `Arguments`) and `anyhoo_logging`. It is a separate package, not part of `anyhoo_firebase`, because
`anyhoo_firebase` is pulled in by every app and adding `firebase_app_check` there would add a native dependency (and
iOS App Attest entitlement questions) to apps that have not opted in.

### Client

- `initializeAppCheck(...)` called from `AppEnvironment.initializeInfrastructure` right after `initializeFirebase`.
  It takes:
  - `arguments` (`Arguments`): with `useFakeData` it does nothing.
  - `AppCheckProviders`: a small class with the provider per platform (`android`, `apple`, `webSiteKey`), with
    defaults of Play Integrity, App Attest with DeviceCheck fallback, and reCAPTCHA Enterprise. The web site key is
    app-specific and stays in the app.
  - `debug` mode: `AndroidDebugProvider` / `AppleDebugProvider` / `WebDebugProvider` for dev and staging flavors and
    for any debug build. Which flavors count as debug is the app's decision, passed in as a bool.
- Emulator: App Check is not enforced by the Firebase emulators. When `arguments.shouldUseFirebaseEmulator()` is
  true, skip activation entirely so a debug token does not need registering for local work.
- `AppCheckHeaders`/`appCheckToken()`: a thin function returning the current token (or `null` on failure), for HTTP
  calls to our own functions that are not callables. Callables send the token automatically.
- Token refresh enabled, failures logged through `anyhoo_logging` and never thrown into app start: **App Check
  failing must not crash startup**. In monitor mode a missing token is harmless; in enforced mode requests fail
  with `permission-denied` and the app's normal error handling shows it.
- No strings, no UI, no routes.

### Server (Dart functions)

Callable functions and Firebase-enforced services (Firestore, Storage) are enforced in the console or with
`enforceAppCheck` on the callable, with no code in the kit. Plain HTTP functions (for example the ones behind
`rejectUnlessInternal`) need to verify the `X-Firebase-AppCheck` header themselves.

- **Prove first:** whether the Dart Admin SDK and `firebase_functions` expose App Check verification
  (`appCheck().verifyToken`) or an `enforceAppCheck` option, and what version. If yes, add
  `rejectUnlessAppCheck(request)` next to `rejectUnlessInternal` in `anyhoo_functions_core` (separate small PR,
  405/401/403 rules like the existing helper, with tests using a fake verifier). If not, the fallback is to verify
  the JWT against Firebase's JWKS (`https://firebaseappcheck.googleapis.com/v1/jwks`) in the same helper. Decide
  after reading the SDK, and record the decision in the PR.
- Replay protection (`limitedUse` tokens plus consume) is out of scope for the first version. Note it in the README
  as the option for the most expensive endpoints.

## Rollout (this goes in the README, as it is where this feature hurts people)

App Check has a metrics-only mode. An app version without the SDK, or a user on a device without Play Integrity
(some custom ROMs), is rejected the moment enforcement is turned on. So per app, in order:

1. Ship the app version with `initializeAppCheck`. Enforcement off.
2. Watch the App Check metrics in the console until nearly all traffic is verified.
3. Enforce one service at a time, cheapest-to-undo first (functions, then Storage, then Firestore).
4. Tie into the app version handler in `anyhoo_functions_core` (`handleGetAppVersion`): do not enforce until the
   minimum supported version is one that has the SDK.

Debug tokens: each developer's debug token has to be registered in the console per project. The README lists the
steps. Never commit a debug token; read it from a `--dart-define` or the log output.

## Steps

One package, one draft PR, based on `main`.

1. Read how `FirebaseInitializer` and `AppEnvironment.initializeInfrastructure` fit together
   (`packages/anyhoo_firebase`, `packages/anyhoo_app_shell`). Decide whether `initializeAppCheck` is called by the
   app or handed in as an optional hook; prefer the app calling it, so the shell stays free of the dependency.
2. Create the package (`./scripts/create_package.sh anyhoo_app_check`). Implement `initializeAppCheck`,
   `AppCheckProviders`, `appCheckToken`. Put the platform plugin behind a tiny interface so tests can fake it
   (`firebase_app_check` has no usable fake; use `mocktail`).
3. Tests: fake data does nothing; emulator does nothing; debug flag selects debug providers; a throwing activation
   is caught and logged; provider defaults per platform (use `debugDefaultTargetPlatformOverride`).
4. README: platform setup that the package cannot do for the app (iOS App Attest capability and entitlement, Android
   Play Integrity enabled in Google Cloud, web reCAPTCHA key and domain), the rollout above, a copy-pasteable
   example, and a "what was not tested" note: **never run on a device or against a real project**.
5. Draft PR. Then the separate small PR for `rejectUnlessAppCheck` in `anyhoo_functions_core` once the server
   question is answered.

## Out of scope

- Turning enforcement on in any real Firebase project, registering debug tokens, or touching an app.
- Replay protection and `limitedUse` tokens.
- Cloud Functions in TypeScript (`functions-triggers`): `onCall({enforceAppCheck: true})` is a one-line app change.
- Any UI. If an app wants an "unsupported device" screen, that is an app decision.

## Risks

- Lockout on enforcement (see Rollout). The package cannot prevent it; the README and the version-handler tie-in are
  the mitigation.
- iOS App Attest needs a real device. Simulators fall back to the debug provider or fail. Say so in the PR.
- Quota: App Attest and Play Integrity have per-project attestation limits (Play Integrity has a daily cap on the
  free tier). Check the current limits before the first large app turns it on.
- Web is the weakest platform (reCAPTCHA can be scripted). Do not oversell it in the README.
