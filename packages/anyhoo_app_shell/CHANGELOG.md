## 0.0.2

* Router helpers that do not depend on any router: `StreamRefreshListenable` (re-run guards when auth changes), `IncomingUrlTracker` (keep the launch URL until the auth guard has used it) and the `InstantPage` / `SlidePage` / `opaqueShellBody` page transitions.

## 0.0.2

* Add `FlavoredAppEnvironment` and `AppFlavor`: a base for the app's `EnvironmentConfig` that answers `flavorName` and `isStaging` from a flavor profile

## 0.0.1

* First version: `bootstrapApp`, `AnyhooAppShell`, `AppEnvironment`, `AppShellSpec` and generic theme settings (`ThemeSettingsCubit`, `ThemeSettingsState`, `ThemeSettingsRepository`).
