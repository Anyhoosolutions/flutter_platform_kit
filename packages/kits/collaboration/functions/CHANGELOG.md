## 0.2.1

- The handlers return `Future<Response> Function(Request)` so they can be passed straight to `firebase.https.onRequest`.

## 0.2.0

- `acceptInviteHandler` and `syncCollaborationAccessHandler`: the HTTP handlers for `acceptInvite` and
  `syncCollaborationAccess`, replacing about 50 lines of per-app wiring.
