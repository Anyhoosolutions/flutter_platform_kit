# Anyhoo Collaboration

Lets an app owner share a document (a recipe, a list, a group) with other people through an invite link, as viewer or editor.
Before these packages the code was copied between apps and had drifted. Three packages now hold it:

| Package | Kind | Used by | Holds |
|---|---|---|---|
| `anyhoo_collaboration_models` | pure Dart | everything | `CollaborationRole`, `CollaborationSettings`, `CollaborativeDocument`, `InviteCode`, `InviteAcceptance` |
| `anyhoo_collaboration_functions` | pure Dart | the app's `functions/` (Dart Cloud Functions) | `AcceptInviteService`, `SyncCollaborationAccessService` |
| `anyhoo_collaboration_flutter` | Flutter | the app's `apps/app` | `CollaborationCubit`, `AcceptInviteCodeCubit`, repositories, `InviteLinkBuilder` |

Pages (the share sheet, QR dialog, accept-invite page) stay in each app: they use the app's strings, theme and router.

## How it works

```
owner taps Share
  CollaborationCubit.getLink            creates inviteCodes/{code}, sets {collection}/{id}/collaboration/info.isCollaborative = true
joiner opens https://app/invite/{code}
  AcceptInviteCodeCubit.acceptInvite    creates inviteAcceptances/{code}-{userId} (status: pending)
  Firestore trigger (TypeScript)        posts the acceptance to the Dart function `acceptInvite`
  AcceptInviteService                   checks the invite and the document; adds the user to accessIds and roles;
                                        sets the acceptance to completed with collectionType and itemId
  AcceptInviteCodeCubit                 sees the completed acceptance and emits inviteAccepted -> the app opens the item
roles change on collaboration/info
  Firestore trigger (TypeScript)        posts path, before, after to the Dart function `syncCollaborationAccess`
  SyncCollaborationAccessService        rewrites accessIds on the parent document
```

`accessIds` lives on the document itself, so security rules only read one field. Clients cannot write it; only the functions do.

## Using it in an app

### 1. Dependencies

Use one `ref` (a tag or commit of `flutter_platform_kit`) for all of them, like the other kit packages.

```yaml
# packages/core_models/pubspec.yaml and functions/pubspec.yaml
dependencies:
  anyhoo_collaboration_models:
    git:
      url: https://github.com/Anyhoosolutions/flutter_platform_kit.git
      path: packages/anyhoo_collaboration_models
      ref: <ref>

# functions/pubspec.yaml
  anyhoo_collaboration_functions:
    git:
      url: https://github.com/Anyhoosolutions/flutter_platform_kit.git
      path: packages/anyhoo_collaboration_functions
      ref: <ref>

# apps/app/pubspec.yaml
  anyhoo_collaboration_flutter:
    git:
      url: https://github.com/Anyhoosolutions/flutter_platform_kit.git
      path: packages/anyhoo_collaboration_flutter
      ref: <ref>
```

Delete the app's own `lib/src/collaboration/` models and import the package instead.
`anyhoo_collaboration_flutter` re-exports the models, so the app only needs that one import.

### 2. Make your document implement `CollaborativeDocument`

```dart
@freezed
abstract class Recipe with _$Recipe implements CollaborativeDocument {
  const factory Recipe({
    required String id,
    required UserId ownerId,
    required String title,
    String? description,            // nullable
    required String ownerName,
    required List<UserId> accessIds,
    // ...
  }) = _Recipe;

  @override
  String get collection => 'recipes';
}
```

A new document is created with `accessIds: [ownerId]`.

### 3. Cloud Functions

Give the package a `DocumentStore` over your Firestore. This one uses `google_cloud_firestore` directly:

```dart
import 'package:anyhoo_collaboration_functions/anyhoo_collaboration_functions.dart';
import 'package:google_cloud_firestore/google_cloud_firestore.dart';

class FirestoreDocumentStore implements DocumentStore {
  FirestoreDocumentStore(this._firestore);
  final Firestore _firestore;

  @override
  Future<Map<String, dynamic>?> getData(String path) async {
    final snapshot = await _firestore.doc(path).get();
    return snapshot.exists ? snapshot.data() : null;
  }

  @override
  Future<T> getDocument<T>(String path, T Function(Map<String, dynamic>) fromJson) async {
    final data = await getData(path);
    if (data == null) throw Exception('Document not found: $path');
    return fromJson(data);
  }

  @override
  Future<void> updateDocument(String path, Map<String, dynamic> data) => _firestore.doc(path).update(data);

  @override
  Future<void> setDocument(String path, Map<String, dynamic> data) => _firestore.doc(path).set(data);
}
```

Then in `functions/bin/server.dart` replace the old service construction:

```dart
final store = FirestoreDocumentStore(firebase.adminApp.firestore());

// acceptInvite
final acceptance = await readData<InviteAcceptance>(request, InviteAcceptance.fromJson);
return AcceptInviteService(store: store).handleAcceptInvite(acceptance);

// syncCollaborationAccess
await SyncCollaborationAccessService(store: store).sync(path: path, before: before, after: after);
```

`handleAcceptInvite` always returns a `Response` (200 on success, 400 with the reason otherwise).
The TypeScript Firestore triggers in `functions-triggers` do not change: they still forward
`inviteAcceptances/{id}` creates and `{collection}/{id}/collaboration/info` updates.

An invite to something that is not a collaborative document, such as joining a club, goes through `customHandlers`:

```dart
AcceptInviteService(
  store: store,
  customHandlers: {
    'clubs': (invite, userId) async {
      // return Response.badRequest(body: '...') to refuse; return null once the user is added.
    },
  },
);
```

The service marks the invite used and the acceptance completed after the handler returns null.

For tests use `InMemoryDocumentStore` (see `packages/anyhoo_collaboration_functions/test`).

### 4. Flutter

```dart
final inviteCodes = FirestoreInviteCodeRepository(firestoreService: firestoreService);
final documents = FirestoreCollaborativeDocumentRepository(firestoreService: firestoreService);
const linkBuilder = InviteLinkBuilder(
  baseUrl: String.fromEnvironment('INVITE_BASE_URL'),
  acceptInvitePath: _acceptInvitePath, // must match your router; default is '/invite/{code}'
);

BlocProvider(
  create: (_) => CollaborationCubit(
    inviteCodeRepository: inviteCodes,
    collaborativeDocumentRepository: documents,
    inviteLinkBuilder: linkBuilder,
    publicProfiles: publicProfiles, // optional: publishes the owner's name for joiners
  ),
);

BlocProvider(
  create: (_) => AcceptInviteCodeCubit(
    inviteCodeRepository: inviteCodes,
    currentUserId: user.id,
    publicProfiles: publicProfiles, // optional
    currentProfile: PublicProfile(id: user.id, displayName: user.name, photoUrl: user.photoUrl),
  ),
);
```

The page asks for a link with:

```dart
cubit.getLink(document, CollaborationRole.editor, CollaborationAction.copy,
    profile: PublicProfile(id: user.id, displayName: user.name, photoUrl: user.photoUrl));
```

and listens for `CollaborationStateDataLinkCreated` (the link to copy or show as a QR code).
The accept page listens to `AcceptInviteCodeCubit` and, on `AcceptInviteCodeInviteAcceptedStateData`, opens
`inviteAcceptance.collectionType` / `itemId`.

For the fake environment, widgetbook and tests use `InMemoryInviteCodeRepository` and `InMemoryCollaborativeDocumentRepository`.
`InMemoryInviteCodeRepository(onAccept: ...)` lets a fake app give the user access like the Cloud Function does.

### 5. Firestore data and rules

| Path | Written by | Notes |
|---|---|---|
| `{collection}/{id}` | owner creates; functions change `accessIds` | `ownerId`, `accessIds`, `title`, `description?`, `ownerName` |
| `{collection}/{id}/collaboration/info` | owner (not `roles`); functions (`roles`) | `isCollaborative`, `roles`, `blockedUserIds`, `grantedBy?` |
| `inviteCodes/{code}` | owner | readable by signed-in users for the preview |
| `inviteAcceptances/{code}-{userId}` | the joiner creates; the function completes | the joiner may delete one that has no `itemId` yet |

Rules (see `clubstack/firestore.rules` for a full example):

```
match /recipes/{id} {
  allow get: if hasAccess(resource);
  allow create: if request.resource.data.ownerId == request.auth.uid
    && request.resource.data.accessIds == [request.auth.uid];
  allow update: if hasAccess(resource) && request.resource.data.accessIds == resource.data.accessIds
    && (isOwner(resource.data.ownerId) || isEditor(id));
  match /collaboration/info {
    allow read, create: if isOwner(ownerOf(id));
    allow update: if isOwner(ownerOf(id)) && request.resource.data.roles == resource.data.roles;
  }
}
match /inviteCodes/{code} {
  allow read: if request.auth != null;
  allow create: if request.auth != null;
  allow update, delete: if resource.data.createdById == request.auth.uid;
}
match /inviteAcceptances/{id} {
  allow create: if request.resource.data.userId == request.auth.uid;
  allow read: if request.auth != null;
  allow delete: if resource.data.userId == request.auth.uid && resource.data.get('itemId', null) == null;
}
```

## Access through another document (`grantedBy`)

Sometimes people should read a document because they belong to *another* document that includes it: members of an event
reading the recipes on its menu, members of a club reading what is on its shelf. `CollaborationSettings.grantedBy` records that:
a map from the id of the granting document to the people it grants access to.

```
recipes/soup/collaboration/info
{ isCollaborative: false, roles: {}, grantedBy: { "event-1": ["carol", "dave"] } }
```

- Read-only: nobody listed gets edit rights. Edit rights come from `roles`.
- It counts even when `isCollaborative` is false.
- Only a Cloud Function writes it, so the access can be taken away again when the link ends.
  Security rules must stop clients writing it: it must be empty on create and unchanged on update.
- `SyncCollaborationAccessService` already turns it into `accessIds` (blocked users are skipped, duplicates removed).
  The app supplies the part that fills it: a function that runs when the granting document changes and, for each document
  it includes, sets `grantedBy[grantingId]` to the right people, or removes that entry.
  Only grant when the owner of the included document is among those people, otherwise anyone who can edit the granting
  document could read a stranger's document by adding its id.
- Apps that do not need this ignore it. It defaults to empty.

The field used to be called `grantedByEvents`. `CollaborationSettings` still reads that name and writes `grantedBy`.
After renaming the field in the rules, copy old values once:

```js
// node migrate_granted_by.js [--dry-run]  (admin access; or the emulator host)
import { initializeApp } from "firebase-admin/app";
import { getFirestore, FieldValue } from "firebase-admin/firestore";

initializeApp();
const db = getFirestore();
const dryRun = process.argv.includes("--dry-run");

for (const doc of await db.collectionGroup("collaboration").get()) {
  if (doc.id !== "info" || doc.get("grantedByEvents") === undefined) continue;
  console.log(doc.ref.path);
  if (dryRun) continue;
  await doc.ref.update({ grantedBy: doc.get("grantedByEvents"), grantedByEvents: FieldValue.delete() });
}
```

Do the rules change first, so a client can never write `grantedBy`, then deploy the code, then run the script.

## Migrating an app

Do these in order; each step leaves the app working.

| App | State today | What to change |
|---|---|---|
| glimpseandnudge, listwhatever | Same as the template. | Swap the model imports; wire `AcceptInviteService` and `SyncCollaborationAccessService` through `DocumentStore`; swap the Flutter feature's repositories, cubits and link builder for the package; keep the pages. |
| shucked | The models are the same; its accept-invite logic is in the TypeScript triggers and there are no Dart collaboration functions. | Swap the models and the Flutter side. Leave the TypeScript as it is, or move it to the Dart function later. |
| snapandsavor | A superset: has `grantedByEvents` (now `grantedBy`) and nullable `description`. | As above, plus rename `grantedByEvents` to `grantedBy` in its rules (4 places), rules tests and event service, and migrate the stored field (see [Access through another document](#access-through-another-document-grantedby)). Keep `sync_event_recipe_access_service.dart` in the app: it fills `grantedBy` from event membership. Change `getLink(user:)` to `getLink(profile:)` and `currentUser:` to `currentProfile:`. |
| clubstack | Same design, different names (`Share*`, `isShared`, `/share/info`). | See [clubstack-migration.md](clubstack-migration.md). It needs a rename and a data migration. |

For each app, keep the old code until its existing tests (cubit tests, the emulator test for accept invite) pass against the package, then delete it.

## Changing these packages

Generated files are committed. After changing a model run `dart run build_runner build` in `packages/anyhoo_collaboration_models`.
Keep `anyhoo_collaboration_models` and `anyhoo_collaboration_functions` free of Flutter imports; Cloud Functions compile them with the plain Dart SDK.
Use the same `ref` for all three packages in an app.
