# anyhoo_collaboration_flutter

The Flutter side of collaboration. Pages (the share sheet, QR dialog, accept-invite page) stay in each app because they use the app's strings and router.

| | |
|---|---|
| `CollaborationCubit` | `getLink` makes or reuses an invite code for a role, turns the document collaborative (every time, awaited) and emits the link with its role. `setSharing` turns sharing on (link) or off (drops the link). |
| `AcceptInviteCodeCubit` | Loads an invite, writes the acceptance, waits for the Cloud Function to complete it |
| `InviteLinkBuilder` | `baseUrl` + the app's accept-invite path |
| `InviteCodeRepository`, `CollaborativeDocumentRepository` | Interfaces, with `Firestore...` and `InMemory...` implementations |

0.2.0 (breaking):
- `getLink(document, role, {action, profile})`: `action` is now a named, optional argument (it was a required third
  positional). Screens that copy a link or show a QR code pass `action: CollaborationAction.copy` or `.qrCode`; a screen
  that just shows the link passes none.
- `getLink` turns sharing on every time and awaits it. Before, an existing valid code skipped it, so turning sharing off and
  asking for a link again showed `isCollaborated: true` while the document stayed unshared.
- `CollaborationStateData.linkCreated(link, action, {required role})`: the state says which role the link is for.
- New `setSharing(document, value, {required role, action, profile})`. `changeCollaborationStatus` now returns a `Future`,
  awaits the change and emits the new `isCollaborated` (off also drops the link).
- `AcceptInviteCodeStateData.inviteAccepted(acceptance, {required role})`: the role of the invite that was accepted.

Differences from the copies in the apps:
- `CollaboratonAction` (typo) is now `CollaborationAction`.
- `getLink(..., user:)` became `getLink(..., profile:)` taking a `PublicProfile`, so the package does not need an app's `User`. Map it with `PublicProfile(id: user.id, displayName: user.name, photoUrl: user.photoUrl)`.
- `InviteLinkBuilder` takes `acceptInvitePath` instead of importing the app's route.
- State classes are plain `Equatable`s, so there is no `LoadableState` to share.

See `docs/anyhoo_collaboration/README.md` for how to wire it into an app.

## As a feature

`CollaborationFeature` wires all of the above in one place. See the Features section of `anyhoo_app_shell`'s README for
the shell and router side.

```dart
final features = <AnyhooFeature>[
  CollaborationFeature<User>(
    inviteLinks: const InviteLinkBuilder(baseUrl: String.fromEnvironment('INVITE_BASE_URL')),
    sharePage: (context, document) =>
        document == null ? const NothingToShare() : CollaborationPage(collaborativeDocument: document),
    acceptInvitePage: (context) => const AcceptInvitePage(),
    fake: useFake,
  ),
];
```

The app's repository providers must supply a `PublicProfileRepository`, and a `FirestoreService` unless `fake` or the
repositories are given (below).
To open a page in-app, push the app's feature route: `FeatureRoutePage(Uri(path: '/share'), extra: document)`.

Optional parameters:

| Parameter | What it does |
|---|---|
| `fake` | Keeps everything in memory, for the fake environment, widgetbook and tests. |
| `inviteCodeRepositoryOf`, `collaborativeDocumentRepositoryOf` | Use these repositories instead of the Firestore ones or the in-memory ones. They get a `BuildContext` below the app's own repository providers, so an app whose repository bundle already has them reads them from there. For an app whose fake data is tied to its own fake documents. |
| `inviteLinksOf` | Builds the `InviteLinkBuilder` the cubits use instead of `inviteLinks`, for example with another base URL in the fake environment. The route path still comes from `inviteLinks`. |
| `acceptTimeout` | How long the accept-invite page waits for the Cloud Function to complete the acceptance. 15 seconds by default, because the first call after a quiet period is a cold start (the Firestore trigger, then the Dart function). |
| `profileOf` | Maps the app's user to a `PublicProfile`. With it, the accept-invite route publishes the joiner's profile when they accept, so the owner can see who joined. Without it nothing is published. |

```dart
CollaborationFeature<User>(
  inviteLinks: const InviteLinkBuilder(baseUrl: String.fromEnvironment('INVITE_BASE_URL')),
  sharePage: ...,
  acceptInvitePage: ...,
  inviteCodeRepositoryOf: (context) => context.read<AppRepositories>().inviteCodeRepository,
  collaborativeDocumentRepositoryOf: (context) => context.read<AppRepositories>().collaborativeDocumentRepository,
  profileOf: (user) => PublicProfile(id: user.id, displayName: user.name, photoUrl: user.photoUrl),
);
```
