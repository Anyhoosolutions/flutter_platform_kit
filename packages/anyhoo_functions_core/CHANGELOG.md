## 0.2.0

- `rejectUnlessAppCheck`: the same kind of guard as `rejectUnlessInternal`, for plain HTTP functions that have to check
  the `X-Firebase-AppCheck` header. The verifier is passed in, so there is no new dependency.

## 0.1.0

- First version. `DocumentStore` (moved from `anyhoo_collaboration_functions`, now with `createDocument`),
  `rejectUnlessInternal`, `appVersionHandler`.
