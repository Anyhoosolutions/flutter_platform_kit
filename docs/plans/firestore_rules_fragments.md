# Plan: shared Firestore rule fragments

## Why

Firestore rules have no imports, so every app's `firestore.rules` repeats its helpers. Sizes: anyhoobeam 46 lines,
glimpseandnudge 47, listwhatever 102, clubstack 291, snapandsavor 367, shucked 401.

Helpers seen in the six files:

- `isAuthenticated()` and `isOwner(userId)`: in all six.
- `hasAccess(doc)` and `accessIdsUnchanged()`: identical in clubstack, listwhatever and shucked. snapandsavor has a
  `hasAccess(data)` variant that uses its own `uid()` helper.
- `groupOwnerId` / `isGroupEditor` (clubstack, shucked) and `listOwnerId` / `isListEditor` (listwhatever): the same idea
  under different names.
- glimpseandnudge's `firestore.rules` has no collaboration rules even though the app has the collaboration feature.
  Find out why (writes only through functions, or a gap) before assuming anything.

Each app also has `rules-tests/` (vitest with the emulator, with `firestore/` and `helpers/`). anyhoobeam has no
vitest config; the template has one.

## Design

- **Source of truth:** rule fragments as plain `.rules` text files in a new package `packages/anyhoo_firestore_rules`
  (for example `fragments/auth.rules`, `fragments/access_ids.rules`, `fragments/collaboration.rules`). It is a Dart
  package so apps depend on it at the same kit ref as everything else.
- **Build:** a Dart executable, `dart run anyhoo_firestore_rules:build`, that reads an app's `rules/app.rules` (the
  app's own functions and `match` blocks, with `// @include auth` style markers) and writes `firestore.rules`. The
  generated file stays committed, so Firebase deploy and the emulator keep working unchanged.
- **Guard:** a test or CI step that regenerates and fails if `firestore.rules` is not up to date.
- **Rules tests:** ship vitest tests for the shared fragments in the package (for example "a non-member cannot read a
  doc whose `accessIds` lacks them"), so the fragments are tested once instead of six times. App tests keep covering
  app collections.
- Fragments only provide helper *functions*. Firestore allows a request when any matching rule allows it, so a shared
  `match` block could widen access by accident. The only `match` blocks allowed are opt-in ones (collaboration
  `info` documents), included explicitly.

## Steps

1. Diff the six `firestore.rules` files and the `rules-tests`; list shared helpers and which are identical.
2. Create the package, write the fragments exactly as they are today, and the build script. Test by rebuilding
   listwhatever's rules from fragments in a scratch copy and diffing against its current file (functionally the same;
   ordering may differ).
3. Write the rules tests for the fragments.
4. README with the include-marker syntax and a CI snippet.
5. Draft PR.

## Out of scope

- Moving any app's collection rules.
- Storage rules (`storage.rules`). Add later if the same duplication shows up.
- Deploying rules.

## Risks

- A rules mistake can open data. Do not change semantics. Compare generated output for each app with its existing
  file and have the app's own rules tests pass before adoption. Adoption PRs must show the `firestore.rules` diff.
- Dart executables in a git dependency: check `dart run <pkg>:<exe>` works for a git-sourced package inside a pub
  workspace. If not, ship the script as a file the app calls by path from `tool/`.
