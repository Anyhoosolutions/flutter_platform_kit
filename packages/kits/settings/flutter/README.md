# anyhoo_settings

Pages that nearly every Anyhoo app has: **profile**, a standard **about** page, a gated **debug** page and a
**theme** settings section. The settings page itself stays in each app: it is a short list composing sections. No dependency on any app, router or translation library: the app passes in strings and maps its
own user type.

## Profile

`ProfilePage<T>` shows the display name (editable), avatar, email and verified state, sign-in methods, change
password, log out and delete account. `ProfileCubit<T>` does the work and keeps the error mapping
(`wrong-password`, `weak-password`, `requires-recent-login`, `no-user`).

### 1. Map your user

`AnyhooUser` only has an `id`, so say where the profile fields live on your user:

```dart
final profileAdapter = ProfileUserAdapter<User>(
  identityOf: (user) => ProfileIdentity(
    name: user.name,
    photoUrl: user.photoUrl,
    email: user.email,
    emailVerified: user.emailVerified,
    isAnonymous: user.isAnonymous,
    providerIds: user.providerIds,
  ),
  withName: (user, name) => user.copyWith(name: name),
);
```

### 2. Map your strings

`ProfileStrings` has one required field per string, so a string added later fails to compile until you map it:

```dart
ProfileStrings profileStrings(Translations t) => ProfileStrings(
  header: t.profilePage.header,
  nameNotSet: t.profilePage.nameNotSet,
  // ... one line per field, see ProfileStrings
  logout: t.appShell.menu.logout,
  formatList: t.formatList,
);
```

### 3. Provide and show it

```dart
BlocProvider(
  create: (context) => ProfileCubit<User>(
    publicProfiles: context.read<PublicProfileCubit>(),
    authCubit: context.read<AnyhooAuthCubit<User>>(),
    adapter: profileAdapter,
  )..load(),
  child: ProfilePage<User>(
    strings: profileStrings(Translations.of(context)),
    extraSections: [Text(t.profilePage.collaborationNote)], // optional, shown under the profile card
  ),
);
```

## About and debug

`AboutPage` shows the version, build date, a licenses button and your own `extraSections` (links, contact). Map
your version model once: `BuildInfo(version:, buildDate:, commitHash:, branch:)`.

The debug page is reached from About and hidden from most people:

| Situation | Debug entry |
| --- | --- |
| Debug build (`alwaysShowDebug: kDebugMode`) | always shown |
| `debugAvailable: true` (your remote flag allows this user) | shown after 7 taps on the version, for this visit |
| otherwise | tapping the version does nothing |

```dart
AboutPage(
  strings: aboutStrings(t),
  build: BuildInfo(version: v.version, buildDate: v.buildDate, commitHash: v.commitHash, branch: v.branch),
  debugAvailable: remoteConfig.debugToolsEnabled,
  alwaysShowDebug: kDebugMode,
  onOpenDebug: () => context.push('/about/debug'),
);

DebugPage(
  strings: debugStrings(t),
  build: build,
  loadBackend: backendVersions.loader, // null if the build has no backend address
  extraSections: [TelemetryDebugSection(tester: tester, strings: telemetryStrings(t))],
);
```

`BackendVersionRepository(endpoint: uri)` asks the `getAppVersion` function which release the backend runs and
returns it as a `BuildInfo`; `loader` is null without an endpoint, so the page says "not configured". Build the
endpoint with `cloudFunctionUri` from `anyhoo_firebase` (the `String.fromEnvironment` lookup must stay in the app,
where the literal is):

```dart
const url = String.fromEnvironment('GET_APP_VERSION_URL');
final backendVersions = BackendVersionRepository(
  endpoint: useEmulator || url.isNotEmpty
      ? cloudFunctionUri(
          functionName: 'get-app-version',
          useEmulator: useEmulator,
          emulatorPort: EmulatorPorts.functions,
          emulatorProjectId: emulatorProjectId,
          deployedUrl: url,
        )
      : null,
);
```

`RemoteConfigDebugSection<AppRemoteConfig>` lists every Remote Config key and value (tap to copy, a "Changed" badge on values that differ from `defaults`); pass the how-to text as `footer`.

`TelemetryDebugSection` comes from `anyhoo_telemetry`: buttons to send a test event, a test error (Sentry and
Crashlytics non-fatal) and a confirmed forced crash. Everything it sends is named `debug_test` or
`TelemetryTestError`, so it can be filtered out of the dashboards.

## Theme settings

```dart
ThemeSettingsSection<AppThemeVariant>(
  strings: themeStrings(t),
  variants: AppThemeVariant.values,
  variantLabel: (variant) => switch (variant) { ... },
);
```

Needs a `ThemeSettingsCubit<AppThemeVariant>` from `anyhoo_app_shell` above it.
