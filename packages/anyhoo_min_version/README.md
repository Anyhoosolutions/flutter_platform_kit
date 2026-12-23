# anyhoo_min_version

A force-update gate. The app reads a minimum version from Remote Config, compares it with its own version, and if it
is too old shows an "Update the app" screen with a link to the store instead of the app. An optional
*recommended* version shows a dismissible banner instead.

Design and reasoning: [`docs/plans/anyhoo_min_version.md`](../../docs/plans/anyhoo_min_version.md).

> **Not tested on a device or against a store.** The logic, the cubit and the widgets are covered by tests. Opening
> the store link has not been tried on a real phone, and store links cannot be tried before the app is published.

## Remote Config keys

Add these to the app's Remote Config defaults and to `remoteconfig.template.json` (`MinVersionKeys.defaults` has
them all, empty).

| Key | Meaning | Default |
| --- | --- | --- |
| `min_version` | Below this, the app is blocked. `1.4.0`. | empty = no minimum |
| `recommended_version` | Below this, a dismissible banner. | empty = none |
| `min_version_android`, `min_version_ios`, `min_version_web` | Per-platform override of `min_version`. | empty = use `min_version` |
| `update_url_android`, `update_url_ios` | Store link. Wins over the app's `StoreLinks`. | empty |

Web is **never blocked** unless the app passes `enforceOnWeb: true`: a reload fetches the new build. The banner still
works on web.

## Rules

- **Fails open.** A missing, empty or unparsable value means no minimum, so a typo in the console cannot lock users
  out. Bad values are logged (`VersionGateCubit`).
- **Dev builds are never blocked.** A version that does not parse (`dev`, the default when `APP_VERSION` is not set)
  is always allowed.
- Compares `major.minor.patch` numerically (`1.10.0` is newer than `1.9.0`). Build metadata (`+46`) and a
  pre-release suffix (`-beta`) are ignored.
- The app's version is `AppVersion().version` from `anyhoo_models`. `anyhoo_deploy` always stamps `APP_VERSION` for
  store builds, so no `package_info_plus` is needed.

## Wiring

Use the same `AnyhooRemoteConfigService` the app's `RemoteConfigCubit` uses; the gate does not set it up. Put the
cubit above `MaterialApp`, and the gate in its `builder`:

```dart
BlocProvider(
  create: (_) => VersionGateCubit(service: remoteConfigService, currentVersion: const AppVersion().version),
  child: MaterialApp.router(
    routerConfig: router,
    builder: (context, child) => VersionGate(
      storeLinks: const StoreLinks(androidPackage: 'com.example.app', appleId: '1234567890'),
      strings: const UpdateRequiredStrings(title: '...', body: '...', button: '...'),
      logo: const AppLogo(),
      child: child!,
    ),
  ),
)
```

No route is involved, so it works before the router exists and cannot be bypassed with a deep link. The page has no
way past it and the Android back button does nothing. While it shows, the app underneath is removed from the tree,
so its navigation state is rebuilt once the minimum is lowered again.

The gate re-evaluates on every Remote Config update and when the app resumes. On resume it calls
`AnyhooRemoteConfigService.refresh()` (added in `anyhoo_remote_config` 0.0.5), which respects the minimum fetch
interval.

Strings are passed as `UpdateRequiredStrings`; the defaults are English.

## Operating it

- Ship the new version, wait for adoption, then raise `min_version` in the **staging** project first, test with an
  old build, then do prod.
- Raise `min_version` only to a version that is already **live in both stores**. Raising it earlier strands every
  user on a screen with a store link to nothing.
- The kill switch is lowering the value. Because the app fails open and re-checks on resume, a mistake fixes itself
  once the app fetches again.
- Remote Config throttles fetches, so a change can take hours to reach a device that fetched recently (12 h by
  default in release builds of the Firebase SDK; the kit's service defaults to 1 h). Do not promise instant
  enforcement. Web has no realtime updates, so an open tab sees a change on its next fetch.
- A user with no network and no cached value is never blocked. That is intended.

## Not included

Server-side rejection of old clients, Android's in-app update API, and campaigns beyond the one banner.
