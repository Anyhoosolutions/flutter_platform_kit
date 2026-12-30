## 0.0.4

* `AnyhooFeature.wrapApp` and `AnyhooFeature.wrapBelowProviders`: two hooks for a feature to wrap the app. `wrapApp` is outside the providers and gets the router, for something that listens for the whole life of the app (the share-intent listener). `wrapBelowProviders` is below them, so it can read the repositories and cubits, for something that starts with the app (notifications). Both default to returning the child.

## 0.0.3

* Add `AnyhooFeature`, `FeatureRoute` and `AppShellSpec.features`: a feature kit registers its repositories, cubits and pages with one list entry.

## 0.0.2

* Add `StagingBanner`, the corner ribbon that marks a staging build. `AnyhooAppShell` now shows it over every page when `isStaging` is true, at the bottom left. Message, location and colour can be changed.

## 0.0.2

* Router helpers that do not depend on any router: `StreamRefreshListenable` (re-run guards when auth changes), `IncomingUrlTracker` (keep the launch URL until the auth guard has used it) and the `InstantPage` / `SlidePage` / `opaqueShellBody` page transitions.

## 0.0.2

* Add `FlavoredAppEnvironment` and `AppFlavor`: a base for the app's `EnvironmentConfig` that answers `flavorName` and `isStaging` from a flavor profile

## 0.0.1

* First version: `bootstrapApp`, `AnyhooAppShell`, `AppEnvironment`, `AppShellSpec` and generic theme settings (`ThemeSettingsCubit`, `ThemeSettingsState`, `ThemeSettingsRepository`).
