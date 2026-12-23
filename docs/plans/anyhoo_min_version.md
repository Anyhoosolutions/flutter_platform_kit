# Plan: `anyhoo_min_version` (force-update gate)

## Why

We want to deprecate things on the backend and, eventually, make users move to a newer app. The app reads a minimum
version from somewhere we control, compares it with its own version, and if it is too old shows an "Update the app"
screen with a link to the store instead of the app.

State on 2026-12-22:

- Nothing like it exists in the kit or in the apps (`grep` for minimum/min version in `anyhoo_app_shell`,
  `anyhoo_models` and clubstack finds nothing).
- Pieces that exist: `AppVersion` in `anyhoo_models` (`version`, `buildNumber`, `flavor`, from `--dart-define`),
  `anyhoo_remote_config` (service, fake, `RemoteConfigCubit`, realtime updates), and `handleGetAppVersion` in
  `anyhoo_functions_core`, which tells what the *backend* deploy is. That last one is the reverse direction (server
  version for the client to read) and is not the answer here.
- Each app already has `remoteconfig.template.json` and a deploy for it.

## Decision: where the minimum lives

**Remote Config.** Compared with the alternatives:

| Option | For | Against |
| --- | --- | --- |
| Remote Config (recommended) | Already in the kit and deployed per app and per Firebase project (staging and prod get separate values for free). Cached on the device, works before sign-in and offline, realtime updates on mobile, no rules, no read costs. | Web has no realtime updates, so a long-lived tab only sees a change on the next fetch. Fetch interval limits apply (12 h by default in release). Fine for a policy that changes a few times a year. |
| Firestore document | Instant, readable by the server too. | Needs a public-read rule, a read on every start, and the app cannot decide before it has network. |
| Backend endpoint (`getAppVersion` style) | Server can enforce too. | An extra call on every start, and it fails exactly when the user is offline. |

Server-side enforcement (reject requests from old clients in the functions) is a separate, later option. The same
Remote Config value can be read there. Out of scope for now.

## Is it a package? Yes, a small one

Roughly 300 lines, identical in every app, and it is the kind of thing that must work the same way everywhere or
users get stuck. It cannot live in `anyhoo_app_shell` because the shell has no Remote Config dependency; it goes in
`packages/anyhoo_min_version`, depending on `anyhoo_remote_config`, `anyhoo_models`, `flutter_bloc` and
`url_launcher`.

## Design

### Remote Config keys (documented in the README, added to each app's template)

| Key | Meaning | Default |
| --- | --- | --- |
| `min_version` | Below this, the app is blocked. Semantic version, `1.4.0`. | empty = no minimum |
| `recommended_version` | Below this, a dismissible "update available" banner. | empty = none |
| `min_version_android`, `min_version_ios`, `min_version_web` | Optional per-platform override of `min_version`. | empty = use `min_version` |
| `update_url_android`, `update_url_ios` | Store links. | built from the app's ids if the app passes them |

Web is never blocked by default: a reload fetches the new build. Apps can opt in.

### Pure logic (no Flutter), `decideVersionGate`

`VersionGate decide({required String current, required String? min, required String? recommended})` returns
`allowed`, `updateRecommended` or `updateRequired`. Rules:

- **Fail open.** Empty, unparsable or missing config means `allowed`. A typo in the console must never lock every
  user out. Log it through `anyhoo_logging`.
- **Dev builds are never blocked.** `current` of `dev` or anything that does not parse as a version is `allowed`.
- Compare semver `major.minor.patch`, ignoring build metadata. Compare build numbers only if a later need appears.
- Table-driven tests, including `1.10.0` vs `1.9.0`, pre-release suffixes, whitespace, and garbage.

### Flutter side

- `VersionGateCubit` takes the Remote Config values stream and the current `AppVersion`, and emits the gate state.
  It re-evaluates on every Remote Config update and when the app resumes (`AppLifecycleListener`), which covers
  "check regularly" without a timer. On resume it triggers a fetch, respecting the minimum fetch interval.
- `VersionGate` widget, used in `MaterialApp.builder`: shows `child` when allowed, a dismissible banner when
  recommended, and `UpdateRequiredPage` in place of the whole app when required. **No route is involved**, so it
  works before the router exists, cannot be navigated around with a deep link, and the package stays free of any
  route type, like the onboarding plan's in-place gate.
- `UpdateRequiredPage` takes `UpdateRequiredStrings` (title, body, button, "later" for the banner) and an app-supplied
  logo or illustration widget. The button calls `onOpenStore`, defaulting to `url_launcher` with the store URL for
  the platform. The page offers no way past it, and Android back must not dismiss it (`PopScope`).
- A `StoreLinks` helper: Android `market://details?id=...` with an https fallback, iOS
  `https://apps.apple.com/app/id<appleId>`. The app gives the package name and Apple ID.
- Fake mode: `FakeAnyhooRemoteConfigService` already exists, so Widgetbook stories for all three states are cheap.
- Strings arrive as a class, per the conventions in the README of this folder.

### Where to read the current version

`AppVersion().version` from `anyhoo_models` (set by `anyhoo_deploy`). Do not add `package_info_plus` unless that
turns out not to be set in store builds; check how `anyhoo_deploy` stamps iOS and Android builds first.

## Steps

One package, one draft PR, based on `main`.

1. Check `anyhoo_deploy`: is `APP_VERSION` always passed for store builds? If not, fix or choose `package_info_plus`.
2. Create the package. Pure `decideVersionGate` with tests first.
3. Cubit with fake Remote Config; tests for update stream, resume, fail-open on bad values.
4. `VersionGate`, `UpdateRequiredPage`, banner, Widgetbook stories (all three states, long German-sized strings).
5. README: keys, how to roll out (below), copy-pasteable `MaterialApp.builder` wiring, and "not tested on a device
   or against a store".
6. Draft PR. Adoption is per app, in the app's repo.

## Operating it (goes in the README)

- Ship the new version, wait for adoption, then raise `min_version` in the **staging** project first and test with
  an old build, then prod.
- Raise `min_version` only to a version that is already live in both stores. Raising it before review finishes
  strands every user on a screen with a store link to nothing.
- The kill switch is lowering the value; because the app fails open and re-checks on resume, a mistake fixes itself
  once the app fetches again.

## Out of scope

- Server-side rejection of old clients.
- In-app updates (Android in-app update API, iOS has none) and phased "soft" campaigns beyond the one banner.
- Changing `handleGetAppVersion`.
- Touching an app or any Firebase project.

## Risks

- **Lockout.** Mitigated by fail-open, dev builds exempt, and the operating rules above. Test the unparsable cases
  hard.
- Remote Config fetch throttling can delay a change by hours on a device that fetched recently. Say so; do not
  promise instant enforcement.
- Store links are per app and cannot be tested before the app is published. Keep them app-supplied.
- A user without network and without a cached value is never blocked. That is intended.
