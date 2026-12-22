# anyhoo_collaboration_functions

Cloud Functions logic (Dart) for collaboration. No Firebase or Flutter imports: your function talks to Firestore
through a small `DocumentStore` interface, so the logic is testable with `InMemoryDocumentStore`.

- `AcceptInviteService.handleAcceptInvite(acceptance)`: run it when a document is created in `inviteAcceptances`.
  Checks the invite and the document, adds the user to `accessIds` and `roles`, bumps `usedCount`, and completes the acceptance.
  Returns a `Response`: 200 means done, 400 says why not.
  `customHandlers` lets a collection other than a collaborative document take an invite, such as joining a club.
- `SyncCollaborationAccessService.sync(path, before, after)`: run it when `{collection}/{id}/collaboration/info` changes.
  Rewrites `accessIds` on the parent document. `nextAccessIds` is the pure function behind it.

See `docs/anyhoo_collaboration/README.md` for wiring it into an app's `functions/bin/server.dart`.

`DocumentStore`, `InMemoryDocumentStore` and `FirestoreDocumentStore` now live in `anyhoo_functions_core`. This package
re-exports them, so existing imports keep working; new code can import `anyhoo_functions_core` directly.
