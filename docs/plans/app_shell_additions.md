# Plan: additions to `anyhoo_app_shell`

Small items found during the comparison that fit the shell package (PR #236) or sit right next to it. Do them as
separate small PRs, after #236 has merged. Each one must reproduce what the apps do today.

## 1. Router auth guard helper

- Every app's `routing/create_app_router.dart` has a similar `_authGuard` and a copy of `_safeRedirectTarget`.
- The onboarding plan already extracts `decideOnboardingRedirect`, including the safe-redirect rules. Do the
  signed-out/login part together with it: one pure function from (signed in, onboarded, top route kind, `from`) to
  an action. Check that all six apps' guards match before folding; clubstack has role-based logic on top.
- Do not name routes in the package. Return data; the app maps it to `LoginRoute` and friends.

## 2. Firebase init and options

- The Firebase init in `lib/app/main/` is nearly the same in each app. The generated `firebase_options*.dart` files
  are per project and stay in the app.
- Move the init sequence (emulator hookup via `useEmulator`, persistence settings, App Check if present) into a
  helper the shell's `AppEnvironment.initializeInfrastructure` can call, such as `initializeFirebase(options,
  useEmulator)`. Check what `anyhoo_firebase` already provides and extend it first.

## 3. Environment config base classes

- `EnvironmentConfig`, `FakeConfig` and `ProductionConfig` have the same shape in every app. glimpseandnudge's pilot
  made `EnvironmentConfig` abstract with `flavorName`, `isStaging` and a `late final Telemetry telemetry`. Offer that
  as a ready-made base class so apps extend it.
- It depends on `anyhoo_telemetry` (PR #242) if it carries `telemetry`. Keep that dependency optional, or put the
  base class where both packages are visible.

## 4. Naming drift (not a package)

- Some apps use `lib/shared`, others `lib/common` for the same thing, and `analysis_options.yaml` excludes differ.
  Pick `common` (most apps use it) and say so in the template docs. A rename is an app-local PR.

## Out of scope

- The router implementation: it stays `kaisel` in the apps.
- Anything that needs translations; those go in the settings or per-feature packages.
