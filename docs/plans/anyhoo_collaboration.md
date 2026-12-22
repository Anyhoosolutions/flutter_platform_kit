# Plan: `anyhoo_collaboration`

Depends on `firestore_rules_fragments`. The invite and access-sync functions already exist in `anyhoo_collaboration_functions`. The Flutter
side can be done first, with the functions and rules following; say in the PR what is missing.

## Why

Sharing a document with other users (a list, a group, an event) is implemented several times with the same shape.

| Piece | Where | Lines | Difference |
| --- | --- | --- | --- |
| Models: `CollaborativeDocument`, `CollaborationSettings`, `CollaborativeDocumentImpl` | `packages/core_models/lib/src/collaboration/` in glimpseandnudge, listwhatever, shucked, snapandsavor | 17 + 26 + 21 | identical in three; snapandsavor 2, 6 and 2 changed lines |
| Repository (interface, Firestore, fake) | `apps/app/lib/app/features/collaboration/repository/collaborativeDocument/` | 33 for the Firestore one | 2 changed lines |
| `CollaborationCubit` and state | `features/collaboration/collaboration/cubit/` | 146 | 8-10 changed lines |
| `CollaborationView`, page, click handlers | `features/collaboration/collaboration/` | ~240 | 18-21 changed lines |
| Functions: accept invite, access sync | `functions/lib/collaboration/` | 152 and 137 | listwhatever 2, snapandsavor 0 and 41 |
| Rules: `collaboration/info` subcollection | `firestore.rules` | | listwhatever has it; glimpse does not |

The feature (repository, cubit, view) exists in glimpseandnudge, listwhatever and snapandsavor. shucked has the models
but no feature and no functions. snapandsavor also has a separate event and recipe access sync
(`sync_event_recipe_access_service.dart`); that is app-specific and stays in the app.

The shared idea (the "collaborative document standard" named in listwhatever's rules): a document carries
`accessIds`, and a `collaboration/info` subdocument holds `isCollaborative`, roles and `blockedUserIds`.

## Design

A Flutter package `packages/anyhoo_collaboration`, with models using freezed and json_serializable as today.

- **Models** move as they are. Check snapandsavor's extra fields first; fold them in if generic, or expose an
  extension point.
- **Repository:** `CollaborativeDocumentRepository` takes the collection path builder as a parameter (an app says
  `(docId) => 'lists/$docId/collaboration'`), so no collection names are hard-coded in the package. The fake stays
  for tests.
- **Cubit and view:** `CollaborationCubit` and `CollaborationView` with a `CollaborationStrings` class (same approach
  as `anyhoo_settings`: no slang in the package) and callbacks for navigation and "share link" actions.
- The app keeps a thin page that wires its document and strings.

The server side lives in `anyhoo_collaboration_functions` and `anyhoo_firestore_rules` (a `collaboration` fragment), not here.

## Steps

1. Diff the apps' collaboration code line by line. Record every difference in the PR description.
2. Create the package; move models, repository, cubit, view from glimpseandnudge (the baseline); parametrize paths and
   strings.
3. Port `collaboration_cubit_test` and the widget tests, plus the widgetbook page. Skip golden tests on Linux (they
   were made on macOS); do not delete them.
4. Ask the user whether glimpse's missing collaboration rules are a bug; fix that in the app, not here.
5. README with an app wiring example.
6. Draft PR.

## Out of scope

- Adopting it (one follow-up PR per app; start with listwhatever, which has the most complete rules).
- snapandsavor's event and recipe access sync.
- Changing the data model. No migration of existing documents.

## Risks

- Each app's `core_models` exports the collaboration models today, and other code and generated JSON depend on them.
  Adoption must keep Firestore field names unchanged. Add a JSON round-trip test with a real document sample from each
  app.
- Largest change of the set. If it passes ~600 lines of review, split models and repository from cubit and view.
