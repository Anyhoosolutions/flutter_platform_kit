# anyhoo_firestore_rules

Firestore rules have no `import`, so every app repeats its helper functions. This package keeps the shared helpers as
**fragments** (plain `.rules` text) and a build step that pastes them into the app's `firestore.rules`.

The generated `firestore.rules` stays committed, so `firebase deploy` and the emulator work as before.

## Using it in an app

1. Depend on the package at the same `ref` as the other kit packages (dev dependency, it is a build tool):

   ```yaml
   dev_dependencies:
     anyhoo_firestore_rules:
       git:
         url: https://github.com/Anyhoosolutions/flutter_platform_kit.git
         path: packages/anyhoo_firestore_rules
         ref: <ref>
   ```

2. Move the app's current `firestore.rules` to `rules/app.rules` and replace the helpers that a fragment provides with
   an include marker:

   ```
   rules_version = '2';

   service cloud.firestore {
     match /databases/{database}/documents {

       // @include auth
       // @include access_ids

       function isListEditor(listId) { ... }   // the app's own helpers stay

       match /lists/{listId} {
         allow get: if hasAccess(resource);
       }
     }
   }
   ```

3. Generate the rules file and commit both:

   ```
   dart run anyhoo_firestore_rules:build            # rules/app.rules -> firestore.rules
   dart run anyhoo_firestore_rules:build --check    # exit 1 if firestore.rules is out of date
   ```

   Options: `--input <file>` (default `rules/app.rules`) and `--output <file>` (default `firestore.rules`).

Never edit `firestore.rules` by hand, the next build overwrites it. Review the `firestore.rules` diff in every PR that
changes `rules/app.rules` or bumps the package `ref`.

### Marker syntax

- `// @include <fragment>` alone on a line (indentation and a trailing `// comment` are fine). The fragment text replaces
  the line and is indented to match.
- Each fragment can be included once. An unknown name fails the build and lists the available ones.
- A fragment can start with `// Needs: auth, access_ids`. The build fails if those are not included as well.
  The line is not copied to the output.

### Fragments from kits

A kit can ship its own rules fragment as `rules/fragments/<name>.rules` in one of its packages (normally the `models`
package). The build reads the package config of the app (`.dart_tool/package_config.json`) and offers the
fragments of every package it lists, next to the ones bundled here:

- Names stay flat: `// @include collaboration`, whichever package provides it. Output is the same as for a bundled fragment.
- The app still has to write the `@include`. Having the dependency never adds rules by itself.
- `// Needs:` works by name across packages, so a kit fragment can need `auth` from here without a pubspec dependency.
- If two packages provide the same name, the build fails and names both. Pick one with
  `// @include <package>:<name>`, for example `// @include anyhoo_collaboration_models:collaboration`.
- `dart run anyhoo_firestore_rules:build --list` prints the fragments available to the app and who provides each.
- The folder is `rules/fragments/`, not `rules/`, because an app's own source is `rules/app.rules`.

In a pub workspace the package config lists every member of the workspace, so an app sees the fragments of kits that
only a sibling app depends on. That is harmless, since nothing is included without the marker.

## Fragments

| Fragment | Needs | Provides |
|---|---|---|
| `auth` | | `isAuthenticated()`, `isOwner(userId)` |
| `access_ids` | `auth` | `hasAccess(doc)` (the signed-in user is in `doc.data.accessIds`), `accessIdsUnchanged()` |
| `collaboration` (in `anyhoo_collaboration_models`) | `auth`, `access_ids` | `canManageCollaboration(ownerId)`, `collaborationRolesUnchanged()`, `grantedByUnchanged()`, and the `inviteCodes` and `inviteAcceptances` match blocks |
| `notifications` (in `anyhoo_notifications_models`) | `auth` | `validDeviceRegistration(data, installId)`, `validNotificationPreferences(data)`, and the `users/{userId}/devices/{installId}` and `users/{userId}/settings/notifications` match blocks |

`auth` and `access_ids` are bundled with this package. `collaboration` and `notifications` ship with their kits, so the app
needs that package resolved (it normally is, through the kit). `dart run anyhoo_firestore_rules:build --list` shows what
the app can include.

Fragments mostly hold *functions*. Firestore allows a request when any matching rule allows it, so a shared `match`
block can widen access by accident. Only `collaboration` and `notifications` have `match` blocks, and an app opts in by including them. Rules
for each collection (and the `collaboration/info` document under it) stay in the app.
See [anyhoo_collaboration](../../docs/anyhoo_collaboration/README.md) for how `accessIds` is kept up to date.

`notifications` only covers the two notification paths, and only the signed-in user can touch them (the server bypasses
rules). If an app already has a broad `users/{userId}/{document=**}` rule it overlaps, since any matching rule that
allows a request wins: check that it is not wider than you want. The fields match `anyhoo_notifications_models`.

## CI guard

Fail the build when someone edits `rules/app.rules` without regenerating:

```yaml
- run: dart pub get
- run: dart run anyhoo_firestore_rules:build --check
```

## Tests

The fragments are tested once, not in every app: `npm test` in this package builds a fixture that includes every
fragment and runs vitest against the Firestore emulator (needs `firebase-tools` on Java 25 or newer, and Dart). The
tests for `auth` and `access_ids` are in `rules-tests/tests/`. A kit's own fragment tests live in that kit, under
`rules-tests/`, and use this package's `rules-tests/helpers.js` and fixture. `dart test` covers the
build step. App tests keep covering the app's own collections.

## Adding or changing a fragment

Change the fragment (`fragments/<name>.rules` here, or `rules/fragments/<name>.rules` in the kit that owns it), add a test
(`rules-tests/tests/` here, or `rules-tests/` in the kit), and explain in the PR what changes for apps that
include it. Do not change what a helper allows without saying so: a mistake here can open data in every app.
