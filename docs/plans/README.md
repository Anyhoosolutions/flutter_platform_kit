# Plans for shared kit packages

Each file here is a self-contained brief for a separate session to build one piece. They come from a comparison of the
six apps (anyhoobeam, clubstack, glimpseandnudge, listwhatever, shucked, snapandsavor), which all started from the
`anyhoo_app_starter` template. Line counts and "N changed lines" figures were measured by diffing the files in the
apps (glimpseandnudge as the baseline) on 2026-12-19. Re-check them before relying on them.

| Plan | What | Size of win | Risk | Suggested order |
| --- | --- | --- | --- | --- |
| [anyhoo_onboarding](anyhoo_onboarding.md) | First-run flow, route guard, in-place gate | small now, grows with apps | low | first |
| [anyhoo_palette](anyhoo_palette.md) | `palette_spec` and the loadable/state-switcher widgets | ~230 lines x5 | very low | 1 |
| [anyhoo_settings](anyhoo_settings.md) | Profile page + cubit, theme section, about page | ~1,000 lines x4-5 | low-medium | 2 |
| [anyhoo_functions_core](anyhoo_functions_core.md) | `DocumentStore`, app version, internal auth (core); quota and request auth (`anyhoo_quota_functions`) | ~500 lines x4-5 | medium | 3 |
| [firestore_rules_fragments](firestore_rules_fragments.md) | Shared rule helpers, built into each app's `firestore.rules` | ~20-60 lines x6, plus tested rules | medium | 4 |
| [anyhoo_collaboration](anyhoo_collaboration.md) | Models, repository, cubit, view for shared documents | ~600 lines x3 plus models x4 | medium-high | 5 |
| [app_shell_additions](app_shell_additions.md) | Auth guard helper, Firebase init, config base classes | small per app | low | alongside any |
| [anyhoo_app_check](anyhoo_app_check.md) | Firebase App Check setup, debug providers, optional server check | small code, rollout risk | medium (lockout on enforcing) | new feature, any time |
| [anyhoo_notifications](anyhoo_notifications.md) | FCM push: models, Flutter registration and settings, Dart sender, rules | new feature, first user clubstack | medium | new feature, after functions_core PR 1 |
| [anyhoo_min_version](anyhoo_min_version.md) | Force-update gate driven by Remote Config, with a store-link page | small, same in every app | low-medium (lockout, so fails open) | new feature, any time |
| [terraform_infrastructure](terraform_infrastructure.md) | Terraform modules for Firebase and Sentry (not a package), `features` map, staging and prod | removes manual setup | medium (never applied to prod without review) | new, after Step 1 research |
| [template_standards](template_standards.md) | CI, dependabot, missing template files | no code | very low | any time |

Order reasoning: the first ones are almost pure copy-moves with identical code, so they prove the "pin one kit
commit, adopt in one app" routine cheaply. Collaboration touches models, Firestore data, functions and rules together,
so it goes last and depends on the functions and rules plans.

## Conventions for every plan

- **SDK.** Use Flutter 3.47.x (Dart 3.13.x). The kit and the apps do not resolve on 3.50.3 (`test`, `freezed`,
  `theme_tailor` pins). `git clone --depth 1 -b 3.47.9 https://github.com/flutter/flutter`.
- **Package layout.** `./scripts/create_package.sh <name>` (see `docs/how_to_new_package.md`), `resolution: workspace`,
  a library export file, README, CHANGELOG, add it to the root `pubspec.yaml` workspace list.
- **Translations.** Slang generates strings inside each app, so a package cannot import them. Widgets take strings
  as a small class of fields or as callbacks, and apps fill it from their own translations. The package supplies
  no strings of its own, apart from overridable defaults for words like "Cancel".
- **Routes.** `AppRoute` is a `sealed class` in each app. A package never names a route. Navigation is a callback.
- **Pinning.** All kit packages in an app must pin the same kit commit, or pub reports a source conflict. Adopting a
  new package means bumping every kit ref in that app together.
- **PRs.** One package, one draft PR, based on `main`. The user squash-merges, so never stack PRs on each other. Open
  the kit PR first; adopting it in an app is a separate PR in that app's repo after the kit PR merges. Do not
  touch an app from the kit PR.
- **Do not commit** the tracked root `pubspec.lock` change that `flutter pub get` causes.
- **Tests.** Widget tests that wait on a mock service's real stream need `tester.runAsync` and a short real
  delay. Do not rely on `dart:ui` typedefs such as `ErrorCallback` being visible on every SDK.
- **Done means:** analyze clean, tests pass in the full workspace, README with a copy-pasteable example, and a PR
  that states what was and was not tested (for example, never run on a device).
- **Behaviour must not change.** The first version of each package reproduces what the apps have today. Cleanups
  and new features come in later PRs, once an app has adopted it.
