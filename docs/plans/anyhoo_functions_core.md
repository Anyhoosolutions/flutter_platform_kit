# Plan: `anyhoo_functions_core` (Dart Firebase functions)

## Why

Every app has `functions/` (Dart Firebase functions) next to `functions-triggers/` (TypeScript). Server code has been
copied between them. Measured against anyhoobeam, in `functions/lib/`:

| Piece | Lines | Difference |
| --- | --- | --- |
| `quota/quota_service.dart` | 150 (glimpse 154) | shucked 0, snapandsavor 0, listwhatever 2, glimpse 6 changed lines |
| `quota/request_auth.dart` | 65-66 | 3 changed lines (glimpse, shucked); not in listwhatever, which has an older `searchAddress/quota.dart` and `quota_store.dart` |
| `quota/quota_types.dart` | 128-153 | per-app `QuotaTypes` constants and default configs (for example glimpse's `briefingWeather`), plus generic types |
| `collaboration/handle_accept_invite.dart` | 152 | listwhatever 2, snapandsavor 0 changed lines vs glimpse |
| `collaboration/sync_collaboration_access_service.dart` | 137 | listwhatever 2, snapandsavor 41 changed lines |
| `appVersion/`, `firestore/firestore_service.dart`, `http/`, `purge/`, `sharing/` | check | check |

Only anyhoobeam and shucked were seen to have `docs/quotas.md`; check the others.

## Design

A pure Dart package `packages/anyhoo_functions_core` (no Flutter), depending on whatever the apps' `functions`
packages use (read `functions/pubspec.yaml`).

- **Quota:** `QuotaService`, `QuotaConfig`, `QuotaPeriod` and the request auth helpers move in. The per-app part, the
  `QuotaTypes` strings and each type's default config, stays in the app and is passed in (for example a
  `Map<String, QuotaConfig>` of seed configs). The generic types must not hard-code any app's quota names.
- **Request auth:** `request_auth.dart` as is.
- **Collaboration functions:** `handle_accept_invite` and the access sync move only after the collaboration models are
  shared. Do those in the `anyhoo_collaboration` plan, not here; they are listed so the two plans agree.
- **App version, Firestore service:** move if identical after checking all six.

The functions are deployed from each app, so each app's `functions/pubspec.yaml` takes the package as a git dependency
at the same kit ref as the Flutter side. Check that the Dart functions build step used by `scripts/` or
`.anyhoo/deploy.yaml` can resolve a git dependency inside a workspace. If not, that is the first thing to prove, with
a throwaway app.

## Steps

1. Read the six apps' `functions/lib/quota/` and list every difference in a table in the PR description.
2. Create the package; copy anyhoobeam's quota code in; move the per-app constants out; port the quota tests (look in
   `functions/test/`).
3. Write down listwhatever's migration in the README: its `searchAddress/quota.dart` predates `request_auth`.
4. Fold the `docs/quotas.md` content into the package README so apps without the doc can link to it.
5. Draft PR.

## Out of scope

- The TypeScript `functions-triggers`. Different language, separate decision.
- App-specific functions (briefing, geocoding, share parsing).
- Deploying: do not run any deploy or touch Firebase projects.

## Risks

- Deploy and build constraints of Dart functions (see above). Prove them before building.
- Quota behaviour guards upstream API limits. Keep it byte-for-byte; add tests rather than refactor.
