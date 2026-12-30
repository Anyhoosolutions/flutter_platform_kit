# Feature kit anatomy

How Anyhoo apps are put together from a shared foundation, reusable **feature kits**, and a thin
app-specific **domain**. Goal: a new app is the starter template plus its business logic, nothing else.

> See also the app audit in the anyhoocentral repo (`docs/feature-kit-audit.md`).

## The three layers

| Layer | What it is | Where it lives | Changes per app? |
|---|---|---|---|
| **Foundation** | Auth, app shell, router, design system, logging, telemetry, remote config, rules generation, deploy | Platform kit packages, stamped out by `templates/anyhoo_app_starter` | No |
| **Feature kits** | Vertical slices several apps need: collaboration, notifications, sharing, address search, onboarding, geocoding | Platform kit, as a package trio | No (configured, not edited) |
| **App domain** | What makes this app this app: HazardPlay scoring, ListWhatever lists, Snap & Savor recipes | The app repo, as `packages/<app>_*` plus screens | Yes |

Rule of thumb: **an app repo holds a feature manifest and its domain packages, and nothing else.**
If a file would be byte-identical in a second app, it belongs in the foundation or a kit.

## Anatomy of a kit: the trio

Each kit has one directory, `packages/kits/<kit>/`, with its members as `models/`, `functions/` and `flutter/` (only the ones it
has). Package names do not change: `packages/kits/collaboration/models` is `anyhoo_collaboration_models`. New members:
`./scripts/create_package.sh <package-name> <kit>/<member>`, then list the kit in `tools/kit_check/kits.json`.

A feature is split by *where the code runs*, because Cloud Functions are pure Dart and cannot import Flutter.

| Package | Depends on | Contains |
|---|---|---|
| `anyhoo_<x>_models` | pure Dart only | Models, enums, Firestore paths and converters, **and pure logic** (calculation, validation, parsing). Abstract interfaces for anything pluggable. |
| `anyhoo_<x>_functions` | `_models`, `anyhoo_functions_core` | Callables and triggers, with one `register(...)` entry point. Server-side services. |
| `anyhoo_<x>` (or `_flutter`) | `_models`, Flutter | Repositories (real and fake), cubits, widgets, pages, route definitions, i18n strings. |

Existing examples: `anyhoo_collaboration_{models,functions,flutter}`, `anyhoo_notifications_{models,functions}` plus
`anyhoo_notifications`, `anyhoo_address_search_{models,functions}` plus `anyhoo_address_search`.

**Shared logic lives in `_models`.** The Cloud Function computes the authoritative result, the app uses the same
code for optimistic UI and tests, and there is only one implementation to keep correct.

Skip the trio when a feature has no server side (a UI-only widget package) or no UI (a pure backend service).
Do not create empty packages for symmetry.

## What every kit must ship

1. **A single public entry file** per package that exports the public API (see `docs/how_to_new_package.md`).
2. **A registration seam** for each runtime, so enabling a kit is one line (examples below):
   - Flutter: a `Feature` object exposing `routes`, `blocProviders`, `repositories` and `i18n`.
   - Functions: exported `Handler`s for its callables and triggers (the app registers them; see the example).
3. **A rules fragment.** Firestore and Storage rules, plus the index definitions it needs, as
   `rules/fragments/<kit>.rules` in the kit's models package. `anyhoo_firestore_rules` finds it through the app's
   dependencies, so the app writes `// @include <kit>` and nothing else.
4. **Fakes.** A fake repository for every real one, so the app's `fake` environment and widgetbook work without Firebase.
5. **Tests**, including rules tests for its rules fragment.
6. **A README** stating: what it provides, how to enable it, what the app must supply (interfaces to implement,
   config values), and which collections it owns.

`tools/kit_check` checks these in CI for every kit listed in `tools/kit_check/kits.json`. The README must have the
sections **What is in it**, **Using it**, **What the app must supply** (flutter and functions members) and
**Collections** (models members). Known gaps are waived there with a reason; see `tools/kit_check/README.md`.

## The app manifest

Each app lists the kits it uses in one place, read by both the Flutter app and the functions:

```dart
// packages/<app>_domain/lib/features.dart
final features = [
  CollaborationFeature(documentType: ...),
  NotificationsFeature(),
  AddressSearchFeature(provider: ...),
];
```

The app's router, providers and rules are derived from this list on the Flutter side. Functions are registered by the
app (see the registration seam below). Adding a kit to an app is then: add the dependency, add one line, run the rules
generator.

## Registration seam: how an app uses a kit

Status: both sides are implemented for the collaboration kit: `AnyhooFeature` on the Flutter side and exported handlers
on the functions side. The address search kit also has an `AnyhooFeature` (`AddressSearchFeature`, repositories only). No app has adopted `AnyhooFeature` yet. Examples are from `glimpseandnudge`, the one app that
already uses the collaboration kit.

### Flutter side

Wired by hand, one kit is in four places (about 25 lines): the repository interface, the production implementation,
the bloc provider, and the route, plus the fake in the fake environment.

```dart
// app_repositories.dart (interface)
CollaborativeDocumentRepository get collaborativeDocumentRepository;

// production_repositories.dart
CollaborativeDocumentRepository get collaborativeDocumentRepository =>
    FirestoreCollaborativeDocumentRepository(/* firestore, converters */);

// bloc_providers_factory.dart
BlocProvider<CollaborationCubit>(
  create: (context) => CollaborationCubit(
    collaborativeDocumentRepository: context.read<CollaborativeDocumentRepository>(),
    /* ... */
  ),
),

// app_routes.dart, app_codec.dart, build_app_page.dart: CollaborationRoute, '/share', CollaborationPage
```

With the kit's `AnyhooFeature`, the app lists it once:

```dart
// app: features.dart
List<AnyhooFeature> buildFeatures({required bool fake}) => [
  CollaborationFeature<User>(
    inviteLinks: const InviteLinkBuilder(baseUrl: inviteBaseUrl),
    sharePage: (context, document) => /* the app's page */,
    acceptInvitePage: (context) => const AcceptInvitePage(),
    fake: fake,
  ),
];

// app_spec.dart
AppSpec(features: features, /* ... */);
```

`AnyhooAppShell` registers the repository and bloc providers. A feature that has to wrap the app (a listener, or something that starts with the app) overrides `wrapApp` or `wrapBelowProviders`. Routes are router-neutral (`FeatureRoute`: a path and a
page builder), because a kit cannot add to the app's sealed route types. The app has **one** route for all kit pages,
written once, and `features.match(uri)` picks the page. See the Features section of the `anyhoo_app_shell` README.

A kit's feature can read what the app provides (`FirestoreService`, `PublicProfileRepository`) through `context.read`.
The page widgets still come from the app, because they use its strings.

### Functions side

Today, each function is about 25 lines in `functions/bin/<app>.dart`: options, secret, auth check, body decoding, the
Firestore store, then the kit's service.

```dart
firebase.https.onRequest(
  name: 'acceptInvite',
  options: HttpsOptions(invoker: Invoker.public(), secrets: [INTERNAL_SECRET_KEY]),
  (Request request) async {
    final validation = validateMethodAndAuth(request);
    if (validation != null) return validation;
    final acceptance = await readData<InviteAcceptance>(request, InviteAcceptance.fromJson);
    final store = FirestoreDocumentStore(firebase.adminApp.firestore());
    return AcceptInviteService(store: store).handleAcceptInvite(acceptance);
  },
);
// ... and the same again for syncCollaborationAccess
```

A kit cannot register its own functions. `firebase_functions` builds the deploy manifest (`functions.yaml`) from
the **app's own source**, and only sees literal `firebase.https.onRequest(name: 'x', options: const HttpsOptions(...))`
calls (`name` and `options` are `@mustBeConst`). A function registered from inside a kit would be served but missing
from the manifest, so its secrets, CORS and instance limits would not be deployed.

So the functions seam is: **the kit exposes plain request handlers (`Future<Response> Function(Request)`), and the app keeps one short, literal `onRequest` per
function.** The body reading, validation, service wiring and status codes live in the kit and are tested there.

```dart
// anyhoo_collaboration_functions
Future<Response> Function(Request) acceptInviteHandler({required DocumentStore Function() store, Map<String, CustomInviteHandler> customHandlers});
Future<Response> Function(Request) syncCollaborationAccessHandler({required DocumentStore Function() store});

// anyhoo_functions_core
Future<Response> Function(Request) internalOnly(String Function() secret, Handler next); // POST + Bearer <secret>, else 405/401

// app: functions/bin/<app>.dart (about 8 lines per function instead of 25)
firebase.https.onRequest(
  name: 'acceptInvite',
  options: HttpsOptions(invoker: Invoker.public(), secrets: [INTERNAL_SECRET_KEY]),
  internalOnly(
    () => INTERNAL_SECRET_KEY.value(),
    acceptInviteHandler(
      store: () => FirestoreDocumentStore(firebase.adminApp.firestore()),
      customHandlers: {'team': handleTeamInvite}, // app-specific, optional
    ),
  ),
);
```

The handlers that exist today. Each package README shows the registration:

| Function | Handler | Package | Wrap in `internalOnly` |
|---|---|---|---|
| `acceptInvite` | `acceptInviteHandler` | `anyhoo_collaboration_functions` | yes |
| `syncCollaborationAccess` | `syncCollaborationAccessHandler` | `anyhoo_collaboration_functions` | yes |
| `searchAddresses` | `searchAddressesHandler` | `anyhoo_address_search_functions` | no, it checks the Firebase ID token |
| `pruneStaleDevices` | `pruneStaleDevicesHandler` | `anyhoo_notifications_functions` | yes |
| `getAppVersion` | `appVersionHandler` | `anyhoo_functions_core` | no, it is public |

`store` is a function because the Admin SDK only exists inside a running function. Secrets stay defined in the app
(`final INTERNAL_SECRET_KEY = defineSecret(...)`) because the manifest records the secret id from that variable name.

Possible later step: generate these literal `onRequest` calls into a checked-in app file from the kits' function
specs, to get closer to one line per kit. That needs proving against a real build and deploy first.

### What the seam has to guarantee

- Flutter: one list, and nothing about a kit appears outside it except its pages and the app's one feature route. Functions: the logic is in the kit, and the app only
  writes the `onRequest` registration, because of the manifest.
- Enabling a kit is: add the dependency, add its list entry (Flutter) or its `onRequest` calls (functions), and run the
  rules generator.
- The app's customisation points are constructor arguments or interfaces (`documentType`, `customInviteHandlers`),
  never edits to kit files.
- The Flutter and functions lists can be generated from one manifest later, but they do not need to start that way.

## Rules for kit boundaries

- **Depend on interfaces, not apps.** A kit asks the app for an abstraction (`CollaborativeDocument`,
  `AddressProvider`); the app supplies the implementation.
- **No kit reaches into another kit's internals.** Share only `_models` types.
- **Kits never import app code.** Dependency direction is always app -> kit -> foundation.
- **Kits own their collections and their rules.** The app does not edit them.
- **Configuration is injected**, not edited: colours, copy, limits, providers.
- **One generated-code setup.** Freezed, json_serializable and slang versions are pinned in the platform kit so
  generated files behave the same in every package.

## Promotion rule: when does code become a kit?

Do not build kits speculatively. One use gives you the wrong seam.

| Situation | Action |
|---|---|
| Used by one app | Keep in the app, ideally behind its own package or folder |
| Copied into a second app | Promote it: extract to a kit, switch both apps to it |
| Identical in three or more apps | Overdue. Treat as foundation |

Signs that code is *already* a kit candidate: same file name in several apps, only the import prefix differs
(`package:hazardplay/` vs `package:shucked/`), or "copy from the last app" appears in a setup checklist.

## Domain packages inside the app repo

Inside an app, a feature gets its own package (not just a folder) when:

- it has logic that both the functions and the Flutter app need (put that logic in `<app>_<x>_models`), or
- it may later be promoted to a kit, or
- it is big and you want the boundary enforced by the pubspec rather than by discipline.

Small, screen-only features stay as `apps/app/lib/app/features/<x>/`.

Suggested domain layout:

```
packages/
  <app>_models/        # domain models, enums, converters
  <app>_logic/         # pure Dart: calculations, validation (used by app and functions)
apps/app/lib/app/features/<x>/   # screens and cubits that only the app needs
functions/lib/<x>/               # thin callables that call <app>_logic
```

## The recreate test

To check the platform is complete, generate a throwaway app from the template, add only domain packages and
screens, and ship. Everything you had to copy or edit that is not domain is a gap. Record gaps in
`docs/feature-kit-audit.md` in anyhoocentral and close them by promotion.

## Versioning

Kits are consumed from other repos, so pin them by git ref or tag, never by a path outside the repo.
Each app upgrade is a small, mechanical change (bump the ref, run `melos run generate`, run tests).
Breaking changes to a kit get a changelog entry and a migration note in its README.
