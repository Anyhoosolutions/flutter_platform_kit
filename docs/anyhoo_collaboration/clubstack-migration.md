# Moving ClubStack to the collaboration packages

ClubStack built the same feature under other names. The packages use the collaboration names, so ClubStack needs a rename,
a data migration, and a plug-in for its club invites. Everything else matches [the main guide](README.md).

## Renames

| ClubStack | Package |
|---|---|
| `ShareRole` | `CollaborationRole` |
| `ShareSettings` (`isShared`) | `CollaborationSettings` (`isCollaborative`) |
| `shareSettingsPath` / `shareSettingsCollection` | `collaborationSettingsPath` / `collaborationSettingsCollection` |
| `ShareableDocument` / `ShareableDocumentImpl` | `CollaborativeDocument` / `CollaborativeDocumentImpl` |
| `ShareableDocumentRepository` (`setSharing`) | `CollaborativeDocumentRepository` (`setCollaborative`) |
| `ShareCubit` / `ShareState` (`isShared`) | `CollaborationCubit` / `CollaborationState` (`isCollaborated`) |
| `SyncShareAccessService` | `SyncCollaborationAccessService` |
| Firestore `groups/{id}/share/info` | `groups/{id}/collaboration/info` |
| Firestore field `isShared` | `isCollaborative` |
| TypeScript trigger `onGroupShareUpdated`, env `DART_SYNC_SHARE_ACCESS_URL` | trigger on `groups/{groupId}/collaboration/info` (the name and env var can stay) |

`CollaborationSettings.fromJson` reads both `isShared` and `isCollaborative`, so old data still loads during the move.
Nothing writes `isShared` any more.

## Club invites

ClubStack's accept-invite function has a branch for `targetCollection == 'clubs'` that makes a membership instead of editing a document.
Move that branch into a custom handler. The package then marks the invite used and the acceptance completed, as it did before.

```dart
AcceptInviteService(
  store: store,
  customHandlers: {
    'clubs': (invite, userId) async {
      final clubId = invite.targetDocId;
      if (invite.permission != CollaborationRole.viewer) {
        return Response.badRequest(body: 'A club invite can only add a member');
      }
      final club = await store.getData('clubs/$clubId');
      if (club == null) return Response.badRequest(body: 'The club does not exist');

      final inviter = await store.getData('users/${invite.createdById}/memberships/$clubId');
      if (inviter?['role'] != ClubRole.admin.name) {
        return Response.badRequest(body: 'The invite was not created by an admin of the club');
      }
      if (await store.getData('users/$userId/memberships/$clubId') != null) {
        return Response.badRequest(body: 'User is already a member of this club');
      }
      await store.setDocument(
        'users/$userId/memberships/$clubId',
        ClubMembership(clubId: clubId, clubName: club['name'] as String? ?? '', role: ClubRole.member).toJson(),
      );
      return null;
    },
  },
);
```

## Order of work

1. **Code first, data second.** Swap in the packages and rename. Because the package still reads `isShared`, the app works on old data.
   Until step 3, writes go to the new path, so do steps 1 to 3 in one release.
2. **Rules.** Change `match /share/info` to `match /collaboration/info` and `isGroupEditor` to read `.../collaboration/info`.
   Keep the old `share/info` rule (read only) until the migration has run.
3. **Migrate the data** once, with admin access, before or at the release:

```js
// node migrate_share_to_collaboration.js   (needs GOOGLE_APPLICATION_CREDENTIALS, or the emulator host)
import { initializeApp } from "firebase-admin/app";
import { getFirestore } from "firebase-admin/firestore";

initializeApp();
const db = getFirestore();
const dryRun = process.argv.includes("--dry-run");

for (const doc of await db.collectionGroup("share").get()) {
  if (doc.id !== "info") continue;
  const { isShared, ...rest } = doc.data();
  const target = doc.ref.parent.parent.collection("collaboration").doc("info");
  console.log(`${doc.ref.path} -> ${target.path}`);
  if (dryRun) continue;
  await target.set({ ...rest, isCollaborative: isShared ?? false });
}
```

   Run it with `--dry-run` first. It copies and does not delete. Delete `share/info` documents later, once the release is out and everything works.
   Run it again just before the release if people changed sharing in between.
4. **TypeScript.** Change the trigger document path to `groups/{groupId}/collaboration/info`, and update `accept_invite.emulator.test.ts`
   (`groups/${id}/share/info` and `isShared` become `.../collaboration/info` and `isCollaborative`) and the patrol tests that seed `isShared`.
5. **Delete** `lib/src/sharing/` from `core_models`, `functions/lib/sharing/handle_accept_invite.dart` and `sync_share_access.dart`,
   and the old Flutter `features/sharing` cubits and repositories. Keep the pages, `qr_code_dialog.dart` and the club invite sheet.

## Not covered

- `functions/lib/sharing/firestore_service.dart` is ClubStack's own service; keep it for other functions. Only the collaboration code moves to `DocumentStore` (use `FirestoreDocumentStore`).
