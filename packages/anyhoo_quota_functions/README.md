# anyhoo_quota_functions

Per-user and global quotas for Cloud Functions written in Dart. Call `QuotaService.consume` before work that costs
money (a paid API, an AI model). One service handles every quota type; each app decides its own types and limits.
Pure Dart, no Flutter imports.

> **Not atomic.** `consume` reads the counters, checks them and writes them back **without a transaction**, because
> it works through `DocumentStore` (from `anyhoo_functions_core`), which has none. Requests that arrive at the same
> moment can all read the same count and all pass, so a limit can be exceeded by about the number of requests in
> flight at that moment. Apps that had a transactional `QuotaService` lose that guarantee when they adopt this
> package. That is fine for limits well below an upstream cap, but not for a hard cap where going over costs money or
> errors. The document layout below is the one the transactional version used, so atomic counting can come back
> later (a `runTransaction` on `DocumentStore`) without migrating data.

## Use it

`functions/pubspec.yaml`, with the same kit `ref` as every other kit package in the app (see
[`anyhoo_functions_core`](../anyhoo_functions_core/README.md) for the git dependency form):

```yaml
dependencies:
  anyhoo_quota_functions: {git: {url: ..., path: packages/anyhoo_quota_functions, ref: <kit commit>}}
  anyhoo_functions_core: {git: {url: ..., path: packages/anyhoo_functions_core, ref: <kit commit>}}
  anyhoo_models: {git: {url: ..., path: packages/anyhoo_models, ref: <kit commit>}}
```

The app keeps its quota type keys and default configs (the package knows none):

```dart
// functions/lib/quota/quota_types.dart
abstract final class QuotaTypes {
  static const geocoding = 'geocoding';
}

/// Geoapify's free tier allows 3,000 requests per day.
const geocodingDefaultConfig = QuotaConfig(
  type: QuotaTypes.geocoding,
  globalLimit: 3000,
  defaultUserLimit: 100,
  period: QuotaPeriod.daily,
);
```

```dart
import 'package:anyhoo_functions_core/anyhoo_functions_core.dart';
import 'package:anyhoo_functions_core/firestore.dart';
import 'package:anyhoo_quota_functions/anyhoo_quota_functions.dart';
import 'package:anyhoo_quota_functions/request_auth.dart';

final quota = QuotaService(store: FirestoreDocumentStore(firebase.adminApp.firestore()));

Future<Response> searchAddresses(Request request) async {
  final uid = await requireFirebaseUid(request, firebase.adminApp);
  if (uid == null) return Response.unauthorized('{"error":"unauthorized"}');
  try {
    await quota.consume(type: QuotaTypes.geocoding, uid: uid, seedIfMissing: geocodingDefaultConfig);
  } on QuotaException catch (e) {
    final status = e.reason == QuotaDenialReason.globalLimit ? 503 : 429;
    return Response(status, body: jsonEncode({'error': e.message, 'reason': e.reason.name}));
  }
  // ... call the paid API
}
```

In tests use `QuotaService(store: InMemoryDocumentStore())`.

`consume` options: `amount` (units to charge, at least 1, for example one per OCR'd image), `now` (for tests),
`enforceUserLimit: false` for system callers such as a scheduler (they still count towards, and are stopped by, the
global limit), and `seedIfMissing`.

`requireFirebaseUid` is in its own import because it needs the Admin SDK; code that only charges quota does not.

## Periods

Each type has a `period` of `daily` or `monthly`. Periods are UTC calendar days or months, so a daily quota resets at
00:00 UTC.

`period` is required. If a `quotaConfig` document has any other value, or none, `QuotaConfig.fromJson` throws, and every
request of that type fails until the document is fixed.

| Period | Period key | Example |
| --- | --- | --- |
| `monthly` | `YYYY-MM` | `2026-11` |
| `daily` | `YYYY-MM-DD` | `2026-11-13` |

## Firestore layout

| Document | Purpose |
| --- | --- |
| `quotaConfig/{type}` | Limits, `period` and `enabled`. Seeded once from the app's default, then Firestore is what counts. |
| `quotaGlobal/{type}_{period}` | Global `count` for the period. |
| `quotaUser/{uid}_{type}_{period}` | Per-user `count`. Optional `limitOverride` replaces the default user limit for that user and period. |

Clients must not read or write these documents. `firestore.rules` has no rule for them, so they are denied by default.
Only the Admin SDK in Cloud Functions touches them.

Example config document (`quotaConfig/geocoding`):

```json
{
  "type": "geocoding",
  "globalLimit": 3000,
  "defaultUserLimit": 100,
  "period": "daily",
  "enabled": true,
  "createdAt": "2026-11-13T00:00:00.000Z"
}
```

Change limits by editing `quotaConfig/{type}` in the Firebase console (or with the Admin SDK). Set `enabled: false` to
deny all new requests of that type with reason `disabled`. You can also change `period` there; the new period key takes
effect on the next request, so counts start again from zero.

Config documents seeded before daily periods existed use `monthlyLimitGlobal` and `defaultUserMonthlyLimit`. Those keys
are still read when the new keys are missing.

Per-user override example on `quotaUser/{uid}_geocoding_2026-11-13`:

```json
{ "uid": "…", "type": "geocoding", "period": "2026-11-13", "count": 12, "limitOverride": 500, "updatedAt": "…" }
```

An override only applies to the period in its document id. For a daily quota, that is one day.

## Denial responses

The package throws `QuotaException(reason, message)`; mapping it to HTTP is up to the function. The apps use:

| Situation | HTTP | `reason` |
| --- | --- | --- |
| User limit reached | `429` | `userLimit` |
| Quota type disabled | `429` | `disabled` |
| Global limit reached | `503` | `globalLimit` |

Body shape: `{ "error": "<message>", "reason": "<reason>" }`.

## Auth

Functions that use quotas need a signed-in user. The app sends the Firebase ID token in `Authorization: Bearer <token>`,
and `requireFirebaseUid` verifies it with the Admin SDK. Missing or invalid auth returns `null`; answer `401`.

In the Functions emulator (`FUNCTIONS_EMULATOR=true` or `1`), the JWT payload is decoded without cryptographic
verification so local testing stays simple. The payload still needs a `uid`, `sub`, or `user_id` claim.

## Adding another quota type

1. Add a key and a default `QuotaConfig` (with its `period`) in the app's `quota_types.dart`.
2. Call `QuotaService.consume(type: …, uid: …, seedIfMissing: …, amount: …)` before the paid work.
3. Map `QuotaException` to the HTTP status and body above.
4. Document the type in the app (type key, what uses it, period, limits).

## Moving an app onto this package

Apps whose `functions/lib/quota/` matches anyhoobeam (anyhootrivia, clubstack, hazardplay, shucked, snapandsavor, and
glimpseandnudge, which also has `enforceUserLimit`): delete `quota_service.dart` and `request_auth.dart`, keep only the
`QuotaTypes` and default configs, and import this package. `QuotaService(firestore: ...)` becomes
`QuotaService(store: FirestoreDocumentStore(firestore))`. The `configRef`, `globalRef` and `userRef` helpers are gone;
use `QuotaService.configPath`, `globalPath` and `userPath`. Existing data keeps working: the layout is unchanged.

**listwhatever** has no `quota/request_auth.dart`, and its address search predates all of this:
`searchAddress/quota.dart` and `quota_store.dart` count in `geocodingQuota/{day}` and `geocodingQuota/{day}/users/{uid}`
with a hard-coded 100 per user and 3,000 global per day, inside a transaction. To move it, add a `geocoding` type with
`period: QuotaPeriod.daily`, 3000 and 100 (the same numbers), replace `FirestoreQuotaStore.consumeSearch` with
`QuotaService.consume`, and delete the two files. Today's counts in `geocodingQuota` are not carried over, so the
first day after the switch starts from zero, and old documents can be deleted afterwards. It also had a transaction, which
this package does not (see the warning at the top).
