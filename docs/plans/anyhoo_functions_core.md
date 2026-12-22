# Plan: `anyhoo_functions_core` and `anyhoo_quota_functions` (Dart Firebase functions)

Two pure Dart packages (no Flutter), split on purpose: `anyhoo_functions_core` holds small things every Dart
function uses, `anyhoo_quota_functions` holds one feature. A package called "core" collects unrelated things, so the
rule is that core only takes code that is generic and used by more than one app.

## Why

Every app has `functions/` (Dart Firebase functions) next to `functions-triggers/` (TypeScript). Server code has been
copied between them. Measured on 2026-12-21 by diffing each file against anyhoobeam's `functions/lib/`:

| Piece | Lines | Difference |
| --- | --- | --- |
| `quota/quota_service.dart` | 150 (glimpse 154) | shucked 0, snapandsavor 0, listwhatever 2, glimpse 6 changed lines |
| `quota/request_auth.dart` | 65-66 | 3 changed lines (glimpse, shucked); not in listwhatever, which has an older `searchAddress/quota.dart` and `quota_store.dart` |
| `quota/quota_types.dart` | 128-153 | per-app `QuotaTypes` constants and default configs (for example glimpse's `briefingWeather`), plus generic types |
| `appVersion/get_app_version.dart` | 27 | shucked, snapandsavor 0; clubstack, glimpse, hazardplay, listwhatever about 22 changed lines (older copy; check) |
| `firestore/firestore_service.dart` | 43 | trivia, glimpse, shucked, snapandsavor 0; hazardplay 5; listwhatever 21 |
| `http/internal_auth.dart` | 20 | only anyhoobeam has it |
| `purge/` (4 files) | 22 to 51 each | only anyhoobeam has it |

The collaboration functions (accept invite, access sync) are **done**: see `anyhoo_collaboration_functions`. They are
not part of this plan.

## Design

### `packages/anyhoo_functions_core`

- **`DocumentStore`** (interface), `FirestoreDocumentStore` and `InMemoryDocumentStore`. They move out of
  `anyhoo_collaboration_functions`, which then depends on core. Keep the export in the collaboration package for one
  release so adopting apps do not break. `FirestoreDocumentStore` stays behind a separate `firestore.dart` import, as
  today, so tests do not pull in the Admin SDK.
- **`FirestoreService`** is replaced by `DocumentStore`: both read and write documents by path, and `DocumentStore`
  is testable in memory. Do not ship both. Check what `getDocument`, `updateDocument` and `addDocument` map to
  (`addDocument` uses `create`, which fails if the document exists; `DocumentStore.setDocument` overwrites, so either
  add a `createDocument` or document the difference). hazardplay and listwhatever differ; read those diffs first.
- **`rejectUnlessInternal(request, secret)`** from `http/internal_auth.dart`, as it is. Generic, 20 lines, only one
  app uses it today, but it is security code that should exist once.
- **App version:** `handleGetAppVersion` and `deployedAppVersion`. They need an `AppVersion` class. Every app has its
  own copy in its own `packages/core_models/lib/src/app_version.dart`, and the kit has none. The kit gets exactly
  one: put `AppVersion` in `anyhoo_models` (pure Dart, already shared with the Flutter side, and its `--dart-define`
  defaults work in both). `anyhoo_functions_core` depends on `anyhoo_models`. The generated `deployed_version.g.dart`
  is written by `anyhoo_deploy` into the app and stays there; the handler takes the map as a parameter, as it does today.
  Adopting apps delete their `core_models` copy and import the kit's.

### `packages/anyhoo_quota_functions`

- **Moves in:** `QuotaService`, `QuotaConfig`, `QuotaPeriod`, `QuotaConsumption`, `QuotaException`,
  `QuotaDenialReason` and the request auth helpers (`request_auth.dart`).
- **Stays in each app:** the `QuotaTypes` strings and each type's default config. They are passed in (for example
  `Map<String, QuotaConfig>` of seed configs, or `seedIfMissing` per call as today). The package must not hard-code
  any app's quota names.
- **Storage:** `QuotaService` takes a `DocumentStore` from core instead of a `Firestore`, so it runs against
  `InMemoryDocumentStore` in tests.

#### Decision: no transactions to start

Today `consume` runs inside `firestore.runTransaction`, so the check and the increment are atomic. `DocumentStore`
has no transactions, so the first version does read, check, then write. Under concurrent requests two calls can both
read the same count and both pass, so a user or the global limit can be exceeded by roughly the number of requests in
flight. That is accepted for now. It is a **deliberate behaviour change**, the one exception to "behaviour must not
change" in the plans README. Therefore:

- State it in the package README and in the PR description, with the limit it can overshoot by.
- Keep the document layout (`quotaConfig/{type}`, `quotaGlobal/{type}_{period}`, `quotaUser/{uid}_{type}_{period}`) and
  field names unchanged, so apps can go back to transactions without a migration.
- Follow-up, not in this plan: add `runTransaction` (or an atomic `increment`) to `DocumentStore` and use it here.

## Deploy constraint (prove first)

The functions are deployed from each app, so each app's `functions/pubspec.yaml` takes the packages as git
dependencies at the same kit ref as the Flutter side. `anyhoo_collaboration_functions` already has to solve this, so
look at how an app consumes it first (git dependency inside a workspace, and the build step in `scripts/` or
`.anyhoo/deploy.yaml`). If that is not proven, it is the first thing to prove, with a throwaway app. The packages use
version ranges for `google_cloud_firestore` and `shelf` (apps get them from `firebase_functions`), so do not pin
them.

## Steps

One package, one draft PR, based on `main`. Do not stack them: the user squash-merges.

**PR 1: `anyhoo_functions_core`**

1. Move `DocumentStore` and its two implementations from `anyhoo_collaboration_functions`; make that package depend
   on core and re-export. Existing tests must pass unchanged.
2. Add `AppVersion` to `anyhoo_models` and the app version handler to core. Port tests.
3. Add `rejectUnlessInternal` with tests (non-POST is 405, empty secret rejected, wrong secret rejected, right secret
   passes).
4. Read the six `firestore_service.dart` diffs, then decide `createDocument`. Record the decision in the PR.
5. README with a copy-pasteable `functions/bin/server.dart` example. Draft PR.

**PR 2: `anyhoo_quota_functions`** (needs PR 1 merged, because it depends on `DocumentStore`)

1. Read the six apps' `functions/lib/quota/` and list every difference in a table in the PR description.
2. Create the package; copy anyhoobeam's quota code in; swap `Firestore` for `DocumentStore`; move the per-app
   constants out; port the quota tests (look in `functions/test/`) and add in-memory ones for limits, disabled and
   seeding.
3. Write down listwhatever's migration in the README: its `searchAddress/quota.dart` predates `request_auth`.
4. Fold the `docs/quotas.md` content into the package README (only anyhoobeam and shucked were seen to have it; check
   the others).
5. README states the no-transaction limitation. Draft PR.

## Out of scope

- **Purge** (`purge_expired_items`, `resolve_storage_bucket`). Generic and worth sharing, but only anyhoobeam has it,
  so there is nothing to deduplicate yet. Move it into `anyhoo_functions_core` when a second app needs it
  (`purge_wiring.dart` stays in the app: it names the `readerItems` collection group and the `expiresAt` field).
  Tracked as a Backlog task on the kanbn board.
- The TypeScript `functions-triggers`. Different language, separate decision.
- App-specific functions (briefing, geocoding, share parsing, sharing).
- Atomic quota (see the decision above).
- Deploying: do not run any deploy or touch Firebase projects. Do not touch an app from the kit PRs.

## Risks

- Deploy and build constraints of Dart functions (see above). Prove them before building.
- Quota guards upstream API limits. Apart from the transaction decision, keep behaviour as it is; add tests rather
  than refactor.
- Moving `DocumentStore` touches a package that is already released. Keep the re-export so nothing breaks.
- `AppVersion` is today a per-app copy. Adopting apps must check that the 22-line difference in four apps is only age
  and not an app-specific field.
