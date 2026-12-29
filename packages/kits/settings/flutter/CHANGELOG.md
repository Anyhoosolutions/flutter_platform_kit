## 0.0.1

- Profile: `ProfilePage`, `ProfileCubit`, `ProfileState`, `ProfileAvatar` and the name, password and delete dialogs,
  moved out of glimpseandnudge. Strings come from `ProfileStrings`; the app's user type is mapped with `ProfileUserAdapter`.
- `AboutPage` (version, build date, licenses, `extraSections`) and `DebugPage` (commit, branch, backend version via `loadBackend`, copy debug info, `extraSections`).
- Debug entry gating: hidden unless `alwaysShowDebug` (debug builds) or `debugAvailable` (app's remote flag) plus 7 taps on the version.
- `ThemeSettingsSection<V>` for the shell's `ThemeSettingsCubit<V>`.
- `RemoteConfigDebugSection<T>`: every Remote Config key and value for the debug page, tap to copy, with a badge on values that differ from the app's defaults.
