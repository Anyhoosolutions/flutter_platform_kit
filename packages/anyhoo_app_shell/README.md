# anyhoo_app_shell

The startup code and root `App` widget that every Anyhoo app used to copy: `bootstrap.dart`, `app.dart`
and the theme settings cubit. Each app now describes what is its own and the shell does the rest.

The router stays in the app. The shell never names a route type, a codec or a page, so there is nothing
in the package that depends on an app's `sealed AppRoute`.

## What it does

`bootstrapApp` starts the app in the order the apps already used:

1. Flutter binding, then your error reporting wrapper, if any (for Sentry, `SentryFlutter.init(appRunner: ...)`).
2. Translations (`locale.init`) and the launch arguments.
3. `AppEnvironment.initializeInfrastructure`.
4. Repositories, auth cubit and remote config cubit from the `AppEnvironment`.
5. The saved theme, read before `runApp` so the first frame already uses it.
6. `runApp(AnyhooAppShell)`.

`AnyhooAppShell` provides the auth, logging, remote config and theme settings cubits, the repository bundle and
`Arguments`. It rebuilds your repository and bloc providers whenever the signed-in user changes (keyed on the
user id), so nothing from one user leaks to the next, and it tells the repository bundle who is signed in
(`SignedInUserBinder.bindSignedInUser`) before it does. Then it builds a `MaterialApp.router` that follows the
theme settings.

## Using it

```dart
// app_shell_types.dart: hide the five type arguments once.
typedef AppEnv = AppEnvironment<User, AppRemoteConfig, AppRepositories>;
typedef AppSpec = AppShellSpec<User, AppRemoteConfig, AppRepositories, AppThemeVariant, KaiselRouterConfig<AppRoute>>;

// AppRepositories implements SignedInUserBinder. Each EnvironmentConfig implements AppEnv.
// To skip repeating flavorName and isStaging, extend FlavoredAppEnvironment instead: the app's FlavorProfile
// implements AppFlavor (name, isStaging) and EnvironmentConfig only declares `flavorProfile`.

Future<void> main() {
  // Constructing the LoggingConfiguration installs logging, so create it before bootstrapApp.
  final loggingCubit = LoggingCubit(maxLogs: 10);
  final loggingConfiguration = LoggingConfiguration(
    logLevel: kDebugMode ? Level.ALL : Level.WARNING,
    loggersAtInfo: const [],
    loggersAtWarning: const ['Kaisel'],
    loggersAtSevere: const [],
    loggingCubit: loggingCubit,
  );

  return bootstrapApp(
    environment: ProductionConfig(),
    spec: AppSpec(
      title: 'Glimpse and Nudge',
      logging: LoggingInfo(cubit: loggingCubit, configuration: loggingConfiguration),
      theme: ThemeInfo(
        variants: AppThemeVariant.values,
        fallbackVariant: AppThemeVariant.fallback,
        lightTheme: AppTheme.lightFor,
        darkTheme: AppTheme.darkFor,
      ),
      // The app's own router, with its routes, codec and auth guard.
      routerBuilder: (authCubit) => createAppRouter(authCubit: authCubit),
      providers: ProvidersInfo(
        repositories: (repositories) => [
          RepositoryProvider<TodosRepository>(create: (_) => repositories.todosRepository),
        ],
        blocs: (authCubit) => [
          BlocProvider<TodosCubit>(create: (context) => TodosCubit(repository: context.read())..loadAll()),
        ],
      ),
      // Translations are generated inside each app (slang), so the shell takes them as callbacks.
      locale: LocaleInfo(
        init: LocaleSettings.useDeviceLocale,
        wrapRoot: (child) => TranslationProvider(child: child),
        localeOf: (context) => TranslationProvider.of(context).flutterLocale,
      ),
      // Needs the router, so it stays in the app. Wraps the whole tree, outside the providers.
      wrapApp: (context, router, app) => ShareIntentListener(router: router, child: app),
      runWithErrorReporting: (appRunner) => SentryFlutter.init((o) => o.dsn = dsn, appRunner: appRunner),
    ),
  );
}
```

## Features

A feature kit can ship an `AnyhooFeature`: its repositories, app-wide cubits and pages in one object. List them once:

```dart
final features = <AnyhooFeature>[
  CollaborationFeature(...),
];

AppSpec createAppSpec(...) => AppSpec(features: features, ...);
```

The shell registers the providers. Repositories go below the app's own, so a feature reads what it needs (such as a
`FirestoreService`) from the app's providers. Cubits go above the app's own, so the app's cubits can read them.

Pages need one route in the app, because a kit cannot add to the app's route types. With `kaisel`:

```dart
// app_routes.dart
final class FeatureRoutePage extends ShellPage {
  const FeatureRoutePage(this.uri, {this.extra});
  final Uri uri;
  final Object? extra; // only set when navigating in-app
  @override
  List<Object?> get props => [uri];
}

// app_codec.dart, as the last case of decode and one case of encode
_ when features.match(uri) != null => _tab(0, [const HomeRoute(), FeatureRoutePage(uri)]),
FeatureRoutePage(:final uri) => uri,

// build_app_page.dart
FeatureRoutePage(:final uri, :final extra) => features.match(uri)!.build(context, extra: extra),
```

Signed-out redirects and onboarding guards stay as they are: they work on locations.

A feature can also wrap the app, with two hooks. Both have no effect unless a feature overrides them.

| Hook | Where | For |
|---|---|---|
| `wrapApp(context, router, app)` | Outside the providers, so it is not rebuilt when the signed-in user changes. The first feature is the outermost, and `AppShellSpec.wrapApp` goes around them all. | Listening for the whole life of the app, with the router, such as the share-intent listener. |
| `wrapBelowProviders(context, child)` | Below the providers, around the `MaterialApp`, so `context.read` finds the app's and every feature's repositories and cubits. Rebuilt for every signed-in user, like the providers, so a feature that must start only once keeps track of that itself. | Starting something when the app has its providers: return a widget that does it in `initState`. |

## What is not in here (on purpose)

- **The router, codec and routes.** Pass in the whole router with `routerBuilder`.
- **Sentry.** `sentry_flutter` is on different major versions across the apps, and one app uses Crashlytics.
  `runWithErrorReporting` is a callback so the shell does not pick one. A small `anyhoo_sentry` package can
  provide that callback later.
- **Share intents.** Not every app uses `receive_sharing_intent`. Use `wrapApp`.
- **Translations.** Slang generates its code inside each app, so a package cannot import it. `LocaleInfo`
  takes `init`, `wrapRoot` and `localeOf` as callbacks.

## Theme settings

`ThemeSettingsCubit<V>`, `ThemeSettingsState<V>` and `ThemeSettingsRepository<V>` are the per-app copies
(93-96% identical in five apps) made generic over the app's enum of themes `V`. The variant is saved by its
enum name, as before, so existing users keep their theme. An app can keep its old names with
`typedef ThemeSettingsCubit = shell.ThemeSettingsCubit<AppThemeVariant>`.

## Behavior that differs from the app copies

- `BlocProvider.value` is used for the auth cubit at the top, not `BlocProvider(create: ...)`, so the shell does
  not close a cubit it does not own.
- The share-intent listener is outside the auth-keyed providers (as before), because `wrapApp` wraps the whole tree.

## Router helpers

The shell still never depends on a router, but these pieces were copied into every app next to its router, so they
live here. None of them import kaisel or go_router.

- `StreamRefreshListenable(authCubit.stream)`: a `ChangeNotifier` that fires on each emission. Pass it to kaisel's
  `reevaluateOn` or go_router's `refreshListenable` so guards run again on sign-in and sign-out. Dispose it with the router.
- `IncomingUrlTracker`: a mixin for the app's URL codec. Call `trackIncoming(uri)` from `decode`; the auth guard calls
  `takeIncoming()` once to get the URL the app was opened with, so an invite link opened while signed out survives login.
- `InstantPage`, `SlidePage` and `opaqueShellBody`: page types for a router's page wrapper (no animation for tab roots,
  slide-in for pushed screens, and an opaque background so the page underneath does not show through).

The auth guard itself stays in the app, because it is typed to the app's route classes.

## Staging banner

On a staging build (`AppEnvironment.isStaging`), the shell draws a `StagingBanner` over every page: an orange corner
ribbon that says STAGING, at the bottom left so it stays clear of the top bar and the add button. Apps do not need to
add it. It is also exported, with `message`, `location` and `color`, for use on its own.
