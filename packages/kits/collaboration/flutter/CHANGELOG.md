## 0.2.3

`AcceptInviteCodeCubit` waits 15 seconds, not 5, for the Cloud Function to complete an acceptance, and
`CollaborationFeature` takes `acceptTimeout`. The first call after a quiet period is a cold start of two functions in a
row (the Firestore trigger, then the Dart function), which went past 5 seconds in the emulator and showed "Error
accepting invite" although the invite was accepted a moment later.

## 0.2.2

`FirestoreCollaborativeDocumentRepository.setCollaborative` creates default settings (`collaboration/info`) when the
document has none, instead of failing on an update of a document that is not there. A group made before collaboration
existed, or whose settings write failed, can now be shared.

## 0.2.1

`CollaborationFeature` takes optional `inviteCodeRepositoryOf`, `collaborativeDocumentRepositoryOf` and `inviteLinksOf`
(use the app's own repositories and invite links instead of the Firestore or in-memory ones) and `profileOf` (the
accept-invite route publishes the joiner's public profile). Nothing changes for apps that do not pass them, except that
the invite link builder is now created with `create` instead of `.value`.

## 0.2.0

Breaking, see the README: `getLink(document, role, {action, profile})`, sharing is turned on every time and awaited, the
state carries the role, new `setSharing`, `changeCollaborationStatus` awaits and emits. Merged from the better parts of
HazardPlay's own cubits.

## 0.1.0

First version.
* `CollaborationFeature`: the repositories, `CollaborationCubit`, `/share` and the accept-invite page as one entry in the app's feature list. Needs `anyhoo_app_shell` 0.0.3.
