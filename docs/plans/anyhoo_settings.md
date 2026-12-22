# Plan: `anyhoo_settings` (profile, theme settings section, about)

## Why

Measured in `apps/app/lib/app/features/`, with glimpseandnudge as the baseline:

| Area | Lines per app | Change vs glimpse |
| --- | --- | --- |
| `profile/profile_page.dart` | 388-391 (listwhatever 494) | anyhoobeam 12, shucked 10, snapandsavor 10, clubstack 35, listwhatever 116 changed lines |
| `profile/cubit/` (`profile_cubit.dart` 148, `profile_state.dart` 29, plus generated freezed) and `profile/repository/` | ~180 + repository | check, likely identical apart from imports |
| `settings/theme/theme_settings_section.dart` | 64 | 93-96% similar |
| `settings/settings_page.dart` | 40-71 | 42-47 changed lines (app-specific composition) |
| `about/about_page.dart` | 37-199 | shucked and snapandsavor 51, others 188-263 |

The profile feature is about 1,000 lines per app including the generated freezed file, and it is nearly the same in
four apps: display name with edit dialog, avatar with initials, email and verified state, sign-in methods, send
verification, change password dialog, logout, delete account dialog, notices and errors mapped to strings. The
differences seen in the diffs are imports and one line (glimpse's `collaborationNote`).

## Design

A package `packages/anyhoo_settings` depending on `anyhoo_auth`, `anyhoo_design_system`, `flutter_bloc`,
`freezed_annotation`. No dependency on any app, router or slang.

### Profile

- Move `ProfileCubit`, `ProfileState` (notice and error enums), the profile repository interface and its Firebase
  implementation, `ProfileAvatar`, and the three dialogs into the package.
- `ProfilePage` takes a `ProfileStrings` class: one field per string it shows today (`header`, `nameNotSet`, `editName`,
  `privateRelay`, `notVerified`, `sendVerification`, `signInMethods`, `changePassword`, `logout`, `deleteAccount`,
  dialog labels, notice and error messages, `guest`, `noEmail`, `verified`, `providerUnknown`), plus a
  `String Function(List<String>) formatList`. Apps build it from their slang translations in one small function.
- Extension points for the app: `List<Widget> extraSections` (glimpse's collaboration note, listwhatever's
  additional 100+ lines), and `onLoggedOut`/`onAccountDeleted` callbacks if navigation is needed. Look at
  listwhatever's extra lines first to see what shape the extension point must have.
- Keep `ProfileCubit` behaviour exactly, including error mapping (`wrongPassword`, `weakPassword`,
  `recentLoginRequired`, generic).

### Theme settings section

- The shell already ships `ThemeSettingsCubit<V>` (PR #236). Add `ThemeSettingsSection<V extends Enum>` here or in
  the shell (decide by dependencies: the shell has no design-system dependency today, so probably here). It takes the
  variant list, a label function per variant, and strings for the dropdowns.
- Depends on PR #236 being merged. Check `main` for `anyhoo_app_shell` before starting; if it is not there yet,
  build the profile part first and leave the theme section for a second PR.

### About page

- Compare the six versions before deciding. shucked and snapandsavor (174 lines, 51 changed lines) are close; the
  others differ a lot. Likely a shared `AboutPageScaffold` (app name, version, build flavor, license button, links
  list) with app-specific slots. Start with the scaffold; do not force the rest.

### Settings page

- Stays in each app. It is a short list composing sections. Only the theme section moves.

## Steps

1. Create the package. Copy the profile files from glimpseandnudge, replace slang references with `ProfileStrings`,
   remove imports of the app.
2. Port glimpse's profile tests and widgetbook story (clubstack's `widgetbook/lib/features/profile/profile_page.dart`
   shows the pattern) and run them against the package.
3. Diff the other five apps' profile code against the package; list every difference in the PR description and say
   which were folded in and which stay as an extension point.
4. About scaffold, then theme section (if #236 is in).
5. README with a copy-pasteable `ProfileStrings` mapping and a CHANGELOG.
6. Draft PR.

## Out of scope

- Changing profile behaviour or UI. Pure move.
- Adopting it in the apps (follow-up PR per app; start with shucked or snapandsavor, which are closest to the package).
- Login and onboarding screens (login lives in `anyhoo_auth`; onboarding has its own plan).

## Risks

- Strings: about 25 profile strings. If one is added, the package version has to be bumped in every app. Make
  `ProfileStrings` a plain class with required named fields, so a missing one fails at compile time.
- Freezed generated files: the package needs its own `build_runner` run. Commit generated files if the kit does so
  for other packages (check `anyhoo_auth`).
