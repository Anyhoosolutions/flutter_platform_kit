# Plan: `anyhoo_onboarding`

A new kit package for the first-run onboarding that apps show a signed-in user once: a list of steps, one
after the other, ending in a form whose values come back as one map. This file is the brief for whoever builds
it. It is written to be read without the conversation it came from.

## Why

- Only glimpseandnudge has a first-run onboarding today. It is about 340 lines in the app: a `PageView` of
  welcome pages and a name page (`apps/app/lib/app/features/onboarding/`), a small `OnboardingCubit`, an
  `OnboardingRoute`, and a redirect in `routing/create_app_router.dart`.
- It should exist in every app, and the apps should not each copy it.
- As much of the handling as possible belongs in the package. The app should only say what the steps are and
  what to do with the values.

## What exists in the apps today (glimpseandnudge)

- **The gate is a router guard.** A signed-in user whose `onboardingCompleted` is false is sent to
  `OnboardingRoute`, which carries the `from` location along. When the flag is saved, the guard sends the user
  on to `from` (or home). Signed-out users never reach it. The relevant code is `_authGuard` in
  `create_app_router.dart` (the `signedIn && !onboarded` and `signedIn && (top is LoginRoute || top is OnboardingRoute)` branches),
  and `_safeRedirectTarget` which only lets same-app paths through.
- **The flag is on the user.** Every app's `packages/core_models/lib/src/user.dart` already has
  `@Default(false) bool onboardingCompleted`.
- **Completing it** (`OnboardingCubit.complete`) saves the display name through the auth cubit, then saves the
  user with `onboardingCompleted: true`. The auth cubit emits the new user, which makes the guard leave the page.
- `OnboardingView` is pure presentation (usable in Widgetbook and goldens). Keep that property.
- **clubstack's `PlayerOnboardingGate`** (`lib/app/features/my_player/player_onboarding_gate.dart`) is a different
  thing: an overlay inside the shell chrome for a player profile, not a first-run route. Leave it alone.

## Design

Three parts, in a new package `packages/anyhoo_onboarding`. It depends on `flutter`, `flutter_bloc`, `bloc`
and `anyhoo_auth`. It must not depend on `anyhoo_app_shell` or on any router package. Apps already provide
their own router and routes, and a `sealed AppRoute` cannot be extended across packages, so the package never
names a route.

### 1. `OnboardingFlow` widget

```dart
OnboardingFlow(
  steps: [
    OnboardingInfoStep(title: 'Welcome', body: '...', image: ...),
    OnboardingInfoStep(title: 'Plan your day', body: '...'),
    OnboardingFormStep(
      key: 'name',                         // where the value goes in the result map
      title: 'What should we call you?',
      builder: (context, field) => TextField(...),   // or ready-made fields, see below
      validator: (value) => value == null || (value as String).trim().isEmpty ? 'Required' : null,
    ),
  ],
  initialValues: {'name': user.name},
  onFinish: (Map<String, Object?> values) async { ... },   // called with everything collected
  isSaving: state.isSaving,
  hasError: state.hasError,
)
```

- Steps are shown one at a time, with Back, Next (Finish on the last step) and progress dots.
  Back keeps what was already entered.
- Info steps and form steps can be mixed in any order, so collecting data on several pages works as well as
  a single last form page. A single shared `Map<String, Object?>` holds all values.
- A step can say whether it is complete. Next is disabled until it is. Validation lives in the step, so "name is
  required" needs no app code.
- Optional per step: `skippable` (off by default). A skipped step leaves its key out of the map.
- `onFinish` receives the whole map. The widget shows the saving state, shows an error and lets the user retry.
- Pure presentation: no cubit or Firebase inside the widget, so Widgetbook and goldens work.
- Include a few ready-made form fields for the common cases (text, a choice list, a switch) so apps do not
  rewrite them, and a `builder` escape hatch for anything else. Start with text and choice; add more when an
  app needs them.
- Styling follows the app theme (`Theme.of(context)`). Do not depend on `anyhoo_design_system` unless it is
  needed; check what the other kit widgets do first.
- Text is passed in by the app (translations are generated inside each app). The package has no strings of its
  own except maybe defaults like "Next" and "Back", which must be overridable.

### 2. `OnboardingCubit<U>`

- Takes the `AnyhooAuthCubit<U>` and an app callback
  `Future<U> Function(U user, Map<String, Object?> values) applyValues`, which returns the user with the
  collected values applied (glimpse: set `name`). The cubit then saves it with `onboardingCompleted: true`.
- Because the user type differs per app, the cubit also needs `U Function(U user) markOnboarded`, or one callback
  that does both. Pick one and keep the surface small. Do not require a shared `User` base class; moving the flag
  into a kit base class is out of scope.
- State: `isSaving`, `hasError`. Errors are logged with `logging` and shown as `hasError`, like the glimpse
  cubit does today.
- A blank required value must do nothing, as in the glimpse cubit, but with validation in the steps this should
  rarely trigger.

### 3. Router guard helper

A plain function that apps call from their own guard, replacing the copied branches:

```dart
OnboardingRedirect decideOnboardingRedirect({
  required bool signedIn,
  required bool onboarded,
  required bool topIsLogin,
  required bool topIsOnboarding,
  String? from,                    // location the user was heading to
})
```

- Returns what the app's guard should do: stay, go to onboarding (carrying a safe `from`), or go home / restore
  `from`. It returns data, not routes, so the package never names a route.
- Move `_safeRedirectTarget` into the package (same rules: must start with `/`, not `//`, no backslash, no
  scheme or authority, not the login path). It is copied in every app, so check the other apps for variants
  first.
- Keep it a pure function so it can be tested without a router.

## Out of scope

- Changing glimpseandnudge or any other app. A separate session is working on glimpseandnudge. The app change
  (swap `onboarding_view.dart` and the guard branches for the package) is a follow-up PR after this one is
  merged.
- A shared `User` base class, and moving `onboardingCompleted` out of each app's `core_models`.
- clubstack's `PlayerOnboardingGate`.
- Persisting a half-finished flow across app restarts. Start over if the app is closed.

## Steps

1. Create the package with `./scripts/create_package.sh anyhoo_onboarding` (see `docs/how_to_new_package.md`),
   add it to the root `pubspec.yaml` workspace list, and copy `analysis_options.yaml` and `LICENSE` from a
   sibling such as `packages/anyhoo_remote_config`. `resolution: workspace`, `sdk: ">=3.13.0 <4.0.0"`.
2. Write the step model and `OnboardingFlow` with widget tests (below).
3. Write `OnboardingCubit` with unit tests.
4. Write `decideOnboardingRedirect` and move the safe-redirect rules in, with unit tests that cover the same
   cases as glimpseandnudge's `test/app/routing/auth_guard_test.dart`.
5. Add a README with a usage example for an app, and a CHANGELOG entry.
6. Add a Widgetbook page if the kit's `widgetbook/` has a place for it.
7. Open a draft PR based on `main`, with a summary and a checklist.

## Tests

- Flow: shows steps in order; Back keeps entered values; Next is disabled until the step is complete; the last
  step finishes with the full map; skippable steps are left out of the map; `onFinish` is called once; an
  error shows and retry works.
- Cubit: applies the values and saves with the flag set; does nothing while already saving; sets `hasError`
  when the save throws.
- Guard helper: signed out, signed in but not onboarded (carries `from`), signed in and onboarded on the login or
  onboarding route (restores a safe `from`), unsafe `from` values (`//evil.com`, `https://x`, `\\x`, `/login`).

## Working notes from the earlier packages (read before starting)

- Use **Flutter 3.47.x**. The kit and the apps do not resolve on Flutter 3.50.3 (`test`, `freezed` and
  `theme_tailor` pins). `git clone --depth 1 -b 3.47.9 https://github.com/flutter/flutter`.
- Run `flutter analyze` and `flutter test` inside the package, in the full kit workspace after `flutter pub get`
  at the repo root.
- `flutter pub get` modifies the tracked root `pubspec.lock`. Do not commit that change.
- `package:flutter/material.dart` shows a deprecation notice on newer Flutter. Other kit packages import it too;
  ignore it.
- In widget tests, anything that waits on a real timer or a stream from a mock service must be wrapped in
  `tester.runAsync`, or the test hangs. Allow a short real delay after it.
- Do not rely on `ErrorCallback`-style typedefs being exported from `package:flutter/foundation.dart`; they are
  not on 3.47.
- Format with the kit's existing style (120 columns, as in the `anyhoo_app_shell` and `anyhoo_telemetry`
  packages).
- Related PRs: `anyhoo_app_shell` (#236) and `anyhoo_telemetry` (#242). The new package is independent of both
  and should be based on `main`. The user squash-merges, so do not stack PRs on each other.

## Done means

- Analyze clean and tests passing in the package.
- README with a copy-pasteable example.
- A draft PR in the kit that states what was tested and what was not (for example, no run on a real device).
