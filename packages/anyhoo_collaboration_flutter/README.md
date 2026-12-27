# anyhoo_collaboration_flutter

The Flutter side of collaboration. Pages (the share sheet, QR dialog, accept-invite page) stay in each app because they use the app's strings and router.

| | |
|---|---|
| `CollaborationCubit` | Makes or reuses an invite code for a role, turns the document collaborative, emits the link to share |
| `AcceptInviteCodeCubit` | Loads an invite, writes the acceptance, waits for the Cloud Function to complete it |
| `InviteLinkBuilder` | `baseUrl` + the app's accept-invite path |
| `InviteCodeRepository`, `CollaborativeDocumentRepository` | Interfaces, with `Firestore...` and `InMemory...` implementations |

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

The app's repository providers must supply a `PublicProfileRepository`, and a `FirestoreService` unless `fake`.
To open a page in-app, push the app's feature route: `FeatureRoutePage(Uri(path: '/share'), extra: document)`.
