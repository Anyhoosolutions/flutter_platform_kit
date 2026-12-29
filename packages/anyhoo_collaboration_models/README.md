# anyhoo_collaboration_models

Pure Dart models for letting people collaborate on a document: roles, per-document settings and invite codes.
Used by both Flutter apps and Cloud Functions, so it **must never import Flutter**.

Part of a stack: this package, then `anyhoo_collaboration_functions` (Cloud Functions) and
`anyhoo_collaboration_flutter` (repositories and cubits). See `docs/anyhoo_collaboration/README.md` for how an app uses them.

## What is in it

| Type | Purpose |
|---|---|
| `CollaborationRole` | `viewer` or `editor` |
| `CollaborationSettings` | Stored at `{collection}/{id}/collaboration/info`: `isCollaborative`, `roles`, `blockedUserIds`, `grantedBy` |
| `CollaborativeDocument` / `CollaborativeDocumentImpl` | The few fields collaboration needs from a document (`ownerId`, `accessIds`, `title`, ...) |
| `InviteCode` / `PreviewData` | Stored at `inviteCodes/{code}` |
| `InviteAcceptance` | Stored at `inviteAcceptances/{code}-{userId}`; a Cloud Function completes it |

`accessIds` stays on the parent document so Firestore rules only have to read one field. A Cloud Function keeps it in sync.

## Notes

- `grantedBy` is optional (defaults to empty): people who can read the document through another document, by that document's id (for example members of an event that has it on its menu). Read-only, and written only by Cloud Functions. Apps without this idea can ignore it. The earlier name `grantedByEvents` is still read.
- `CollaborativeDocument.description` is nullable.
- `CollaborationSettings.fromJson` also reads the old ClubStack field name `isShared`; it always writes `isCollaborative`.
- Generated files are committed. After changing a model run `dart run build_runner build` in this folder.
  `build.yaml` sets `explicit_to_json: true`, which the nested `PreviewData` needs.

## Rules fragment

`rules/fragments/collaboration.rules` is the Firestore rules fragment for this kit. It needs `auth` and `access_ids` from
`anyhoo_firestore_rules`. Include it in the app's `rules/app.rules` with `// @include collaboration` and run
`dart run anyhoo_firestore_rules:build`. Its emulator tests are in `rules-tests/`; run them with `npm test` in
`packages/anyhoo_firestore_rules`.
