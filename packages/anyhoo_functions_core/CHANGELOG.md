## 0.3.2

- `appVersionHandler` returns `Future<Response> Function(Request)` so it can be passed straight to
  `firebase.https.onRequest`.

## 0.3.1

- `internalOnly` returns `Future<Response> Function(Request)`, which is what `firebase.https.onRequest` takes; shelf's
  `Handler` (`FutureOr`) did not fit.

## 0.3.0

- `internalOnly(secret, handler)` and `readJson(request, fromJson)`: small helpers so a kit can expose a plain HTTP
  `Handler` and the app only writes the `onRequest` registration.

## 0.2.0

- `rejectUnlessAppCheck`: the same kind of guard as `rejectUnlessInternal`, for plain HTTP functions that have to check
  the `X-Firebase-AppCheck` header. The verifier is passed in, so there is no new dependency.

## 0.1.0

- First version. `DocumentStore` (moved from `anyhoo_collaboration_functions`, now with `createDocument`),
  `rejectUnlessInternal`, `appVersionHandler`.
