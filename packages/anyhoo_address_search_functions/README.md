# anyhoo_address_search_functions

Address search for Cloud Functions written in Dart. It wraps [Geoapify](https://www.geoapify.com/) and
**charges the `geocoding` quota before every provider call**, so an app that uses this package cannot
forget the check. The `GeocodingResult` and `AddressSearchResponse` types live in `anyhoo_address_search_models`, so
the client and the backend share them.

## Wire format

`POST {"query": "..."}` with `Authorization: Bearer <Firebase ID token>`.

| Status | Meaning |
| --- | --- |
| 200 | `{"results": [{displayName, latitude, longitude}]}` |
| 400 | Missing or blank query |
| 401 | Not signed in |
| 405 | Not a POST |
| 429 | User limit reached, or the quota is disabled |
| 503 | Global limit reached |
| 502 | Geoapify failed |

## Use

```dart
final GEOAPIFY_API_KEY = defineSecret('GEOAPIFY_API_KEY');

firebase.https.onRequest(
  name: 'searchAddresses',
  options: HttpsOptions(
    cors: const Cors(['*']),
    invoker: const Invoker.public(),
    maxInstances: const Instances(10),
    secrets: [GEOAPIFY_API_KEY],
  ),
  (Request request) {
    // The emulator serves fixed places, so local runs need no key and spend no quota.
    final AddressSearch search = isFunctionsEmulator()
        ? searchFakeAddresses
        : GeoapifyGeocoder(apiKey: GEOAPIFY_API_KEY.value()).search;
    return handleSearchAddresses(
      request,
      authenticate: (request) => requireFirebaseUid(request, firebase.adminApp),
      service: AddressSearchService(
        consumeQuota: quotaServiceConsumer(QuotaService(store: store)),
        search: search,
      ),
    );
  },
);
```

`requireFirebaseUid` comes from `package:anyhoo_quota_functions/request_auth.dart`.

## Quota

The first search seeds `quotaConfig/geocoding` from `geocodingDefaultConfig` (3,000 a day overall, which
is Geoapify's free tier, and 100 a day per user). Change the numbers in Firestore afterwards; the code
never overwrites them.
