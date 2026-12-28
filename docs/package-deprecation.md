# Package deprecation candidates

Status: draft proposal. Nothing is deprecated or removed by this doc.

Companion to `package-classification.md`. Rule of thumb from there: **widgets belong in `anyhoo_design_system`**, and
packages nobody uses should go. This doc checks the candidates against real usage in the apps.

Usage was counted on 2026-12-28 in the checkouts under `~/git`: a package is **declared** if an app's pubspec lists it
and **imported** if a Dart file imports it. Declared but never imported means a dead dependency.

## Findings

| Package | Files | Apps declaring / importing | Verdict |
|---|---|---|---|
| `anyhoo_search_bar` | 1 widget | 4 declare it, **0 import it** | Deprecate and remove. |
| `anyhoo_shimmer` | 5 | 3 declare it; `anyhoo_games` (3 files) and `anyhootrivia` (5 files) import it; `anyhoocentral` declares it unused | Merge into `anyhoo_design_system`, then deprecate. |
| `anyhoo_image_selector` | 9, with a cubit and a stock photo page | `anyhoocentral` (1 file), `anyhoo_games` (2), `anyhootrivia` (3) | **Keep.** It is a feature, not a plain widget. Candidate kit (see classification). |
| `anyhoo_form_builder_widgets` | 12 form controls | declared in 9 apps; imported in `listwhatever` (2 files), `glimpseandnudge`, `clubstack`, `snapandsavor`, `anyhoocentral` (1 each); declared but unused in 4 apps | Keep forms out of the design system. Replacement package undecided. |
| `anyhoo_form_builder` | none tracked | not in git, not in the workspace | Leftover local folder (only `.dart_tool`, `lib`, `test`, a lockfile). Delete locally. |

`anyhoo_map` was not asked about: it is used by `listwhatever` (8 files) only. Leave it for now.

## Proposed actions

### 1. `anyhoo_search_bar`: remove
- Nothing imports it. Remove the dependency from the four apps that declare it, and from the kit's `widgetbook`.
- Mark it deprecated in the README and CHANGELOG, then delete the package after the apps have dropped it.
- If an app later needs a search field, it goes in the design system.

### 2. `anyhoo_shimmer`: merge into the design system
- The design system already has `widgets/progress/anyhoo_skeleton.dart`. Check whether the shimmer package's
  `ShimmerLoading` and `Shimmer` can be folded into the skeleton, or live next to it.
- Re-export nothing: the apps that import it (`anyhoo_games`, `anyhootrivia`) switch to `anyhoo_design_system`.
- Then deprecate `anyhoo_shimmer`.

### 3. `anyhoo_form_builder_widgets`: keep forms out of the design system
Decision: the design system should not depend on `flutter_form_builder` or `form_builder_validators`, so the form
controls do **not** move into it. They stay in a separate package. Whether that is the current package renamed,
a slimmer rewrite, or something else is **not decided yet** and can wait.

- Today it already depends on `anyhoo_design_system` (right direction) and on `anyhoo_widget_extension_methods`.
- Five apps import it, so any replacement needs a migration path.
- What can be decided now: plain widgets in it that do not need form builder (for example `anyhoo_filter_chip`)
  can move into the design system whenever convenient.
- Deprecating it only makes sense once the replacement exists and is named, so the deprecation notice can point to it.

### 4. `anyhoo_image_selector`: keep, reclassify
Not a deprecation. It has state and a stock photo flow, so it behaves like a kit with a `flutter` member.

### 5. `anyhoo_form_builder`: delete the local folder
Untracked, so nothing to do in git. Mentioned so nobody mistakes it for a package.

## Process for each deprecation

1. Release a version that marks the package deprecated (README banner, CHANGELOG, `discontinued` in pubspec when it
   is pub-style) and names the replacement.
2. Drop it from the apps' pubspecs, starting with the declared-but-unused ones. Apps pin the kit by `ref`, so each app
   does this when it next bumps.
3. Delete the package from the kit repo once no app pins a `ref` that needs it.

Doing deprecations before the directory move in `package-classification.md` means fewer packages to move.

## Open questions

- What is the form controls package: this one renamed, or a new one? (Not a design system dependency, decided.)
- Does `anyhoo_skeleton` already cover what `anyhoo_shimmer` does, or does shimmer need to keep its own animation?
- Should `anyhoo_map` be reviewed in the same pass?
