# anyhoo_functions_core

Small building blocks for Cloud Functions written in Dart. Pure Dart, no Flutter imports: Cloud Functions compile it
with the plain Dart SDK.

- `DocumentStore`: the Firestore surface your function needs (`getDocument`, `getData`, `createDocument`,
  `setDocument`, `updateDocument`), so services are testable with `InMemoryDocumentStore`. In a function use
  `FirestoreDocumentStore` from `package:anyhoo_functions_core/firestore.dart`. `createDocument` fails if the
  document exists, `setDocument` overwrites.
- `rejectUnlessInternal(request, secret)`: returns a 405 or 401 `Response` unless the request is a POST with
  `Authorization: Bearer <secret>`. An empty secret rejects everyone. Use it on endpoints only a scheduler or another
  function should call.
- `internalOnly(secret, handler)`: wraps a handler in `rejectUnlessInternal`. `secret` is a function so a Cloud Functions
  secret is read per request: `internalOnly(() => INTERNAL_SECRET_KEY.value(), handler)`.
- `readJson(request, fromJson)`: reads a JSON object body into a `T`; throws `FormatException` for anything else, so a
  handler can answer 400.
- `rejectUnlessAppCheck(request, verify)`: async; returns a 405, 401 (no `X-Firebase-AppCheck` header) or 403 (`verify`
  threw) `Response` unless the request is a POST with a valid App Check token. Pass the Admin SDK in as the verifier:
  `(token) => app.appCheck().verifyToken(token)`. It fails closed. Enforce callables and Firebase services in the
  console instead. See `anyhoo_app_check` for the client and the rollout order (do not enforce before the minimum app
  version has the SDK).
- `appVersionHandler(stamp)` and `deployedAppVersion(stamp)`: answer with the deployed `AppVersion` (from
  `anyhoo_models`). `stamp` is the map from the app's `deployed_version.g.dart`, which `anyhoo_deploy` writes just
  before a backend deploy.

## Use it in an app

`functions/pubspec.yaml`, with the same kit `ref` as every other kit package in the app:

```yaml
dependencies:
  anyhoo_functions_core:
    git:
      url: https://github.com/Anyhoosolutions/flutter_platform_kit.git
      path: packages/anyhoo_functions_core
      ref: <kit commit>
  anyhoo_models:
    git:
      url: https://github.com/Anyhoosolutions/flutter_platform_kit.git
      path: packages/anyhoo_models
      ref: <kit commit>
```

```dart
import 'package:anyhoo_functions_core/anyhoo_functions_core.dart';
import 'package:anyhoo_functions_core/firestore.dart';

import 'appVersion/deployed_version.g.dart';

final store = FirestoreDocumentStore(firebase.adminApp.firestore());
final getAppVersion = appVersionHandler(deployedVersion);

Future<Response> purge(Request request) async {
  final rejected = rejectUnlessInternal(request, internalSecret);
  if (rejected != null) return rejected;
  // ...
}
```

Moving from the app's own copies: delete `functions/lib/firestore/firestore_service.dart` and use `DocumentStore`
(`addDocument` is `createDocument`, `updateDocument` is the same), delete `appVersion/get_app_version.dart`, and
delete the app's `AppVersion` in `core_models` in favour of the one in `anyhoo_models`.

`anyhoo_collaboration_functions` re-exports `DocumentStore`, `InMemoryDocumentStore` and its `firestore.dart`, so
existing imports keep working.
