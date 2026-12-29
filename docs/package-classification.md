# Package classification and layout

Status: the kits are moved (`packages/kits/<kit>/{models,functions,flutter}`); foundation, ui and tools are still flat
under `packages/`. Consumers migrate with `tools/kit_check/kit_paths.py` (see below).

Not every package should follow the feature-kit standard in `feature-kit-anatomy.md`. This doc says which do, which
do not, and what it would take to group them in directories.

## Two levels of standard

1. **Baseline, every package** (`how_to_new_package.md`): one public entry file exporting the API, a README, a
   CHANGELOG, tests where there is logic.
2. **Kit standard, feature kits only** (`feature-kit-anatomy.md`): the `_models` / `_functions` / Flutter trio (skip
   a member that has nothing to hold), a registration seam per runtime, a rules fragment, fakes, rules tests.

## Classification

| Group | Packages | Standard |
|---|---|---|
| **kits** | `collaboration`, `notifications`, `address_search`, `telemetry`, `app_check`, `min_version`, `settings`, `onboarding`, `sharing` (see below) | Baseline + kit standard, with only the members that exist |
| **foundation** | `core`, `models`, `app_shell`, `router`, `auth`, `firebase`, `logging`, `remote_config`, `firestore_rules`, `firestore_converters`, `functions_core`, `quota_functions` | Baseline |
| **ui** | `design_system`, `shimmer`, `search_bar`, `map`, `image_selector`, `form_builder`, `form_builder_widgets`, `cubit_helpers`, `extension_methods`, `widget_extension_methods` | Baseline |
| **tools** | `screenshot_kit`, `widgetbook_wrappers` | Baseline |

### Principle

A package is a **kit** when an app *enables* it (one list entry, one registration, one rules fragment), whether or
not it has all three parts. A kit with only a Flutter package is still a kit: apps then use every kit the same way,
and the anatomy already says to skip members that have nothing to hold.

**Layering rule:** foundation never depends on a kit. So a package that foundation depends on stays in foundation, even
if it looks like a feature. `logging` (used by `core`, `auth`, `app_shell`, `firebase`) and `remote_config` (used by
`app_shell`) stay foundation for that reason. `telemetry`, `app_check` and `min_version` have no dependents inside the
repo, so they can be kits.

### Judgement calls (decide before moving)

| Package | Question | Leaning |
|---|---|---|
| `min_version` | Its server handler (`appVersionHandler`) lives in `functions_core` today. | kit; move the handler into a `functions` package when the kit is reshaped |
| `sharing` | Overlaps with collaboration. Is it a kit, or part of the collaboration kit? | decide with the collaboration owner |
| `quota_functions` | Server-only, used by `address_search_functions`. | foundation (a backend service) |
| `models` | Shared by auth, core, app_shell. | foundation |

Rule for new packages: if an app enables it, it is a kit. If other packages build on it, it is foundation. UI-only
building blocks go in ui, dev tooling in tools.

### Firestore rules fragments

`anyhoo_firestore_rules` today holds the build step plus all fragments (`auth`, `access_ids`, `collaboration`,
`notifications`). The kit standard already says each kit ships its rules fragment, so:

- The build step and the genuinely shared helpers (`auth`, `access_ids`) stay in `firestore_rules` (foundation).
- `collaboration.rules` and `notifications.rules` move into their kits (`rules/fragments/<kit>.rules` in the kit's `models`
  package, since it is pure data and next to the paths and converters the rules protect), along with their rules tests.
- The build step must then find fragments in the app's dependencies instead of its own folder. That is a design change
  to `firestore_rules`, so it needs its own task, with the same constraint as before: the generated `firestore.rules`
  must stay byte-compatible for existing apps.

How the builder finds fragments today: `RulesBuilder.bundled()` resolves its own package and reads one folder,
`fragments/`. `// @include <name>` is a flat name, looked up as `<name>.rules` there. An unknown name fails and lists
the available ones. `// Needs:` is checked by name.

Proposed lookup:

- The builder reads the app's `.dart_tool/package_config.json` and collects `rules/fragments/*.rules` from **every package the
  app depends on**, plus its own bundled `fragments/`. A kit only contributes fragments when the app depends on it, so
  enabling a kit is still the dependency plus an explicit `// @include`. Having the dependency never widens access by
  itself.
- The folder is `rules/fragments/`, not `rules/`: an app's own source is `rules/app.rules`, and the app is in its own
  package config, so scanning `rules/` would treat it as a fragment named `app`.
- Names stay flat and unprefixed (`// @include collaboration`), so existing `rules/app.rules` files and the generated
  output do not change.
- Two packages providing the same name fails the build and names both packages. An optional qualified form
  `// @include anyhoo_collaboration_models:collaboration` is accepted to disambiguate, but nothing needs it today.
- `Needs:` keeps working by name across packages, so `collaboration` can still need `auth` and `access_ids` from
  `firestore_rules`. This is resolved when the app builds its rules, so a kit does not need a pubspec dependency on
  `anyhoo_firestore_rules`.
- The unknown-name error lists each available fragment with the package that provides it.

## Proposed layout

One directory per kit, containing its members under short names:

```
packages/
  kits/
    collaboration/   models/  functions/  flutter/
    notifications/   models/  functions/  flutter/
    address_search/  models/  functions/  flutter/
    app_check/       flutter/
    settings/        flutter/
    ...
  foundation/   core, models, app_shell, router, auth, firebase, ...
  ui/           design_system, shimmer, search_bar, map, ...
  tools/        screenshot_kit, widgetbook_wrappers
```

Package names do not change (`packages/kits/collaboration/models` is still `anyhoo_collaboration_models`), so Dart
imports do not change. Only the folders move. The directory grouping makes the three parts of a kit visible at a
glance, and a kit with a missing member is obvious. Cost: a few more path segments, and the folder name no longer
equals the package name, so tooling must not assume it does (check `create_package.sh`, `docs/toc.json` paths, CI globs).

### Out of scope here

- Deprecating and removing unused packages, especially in the ui group. Separate task. Do it first if possible: every
  package removed is one fewer to move.

## What a move touches

### In this repo (`flutter_platform_kit`)

- Root `pubspec.yaml`: the `workspace:` list (`packages/anyhoo_x` becomes `packages/<group>/anyhoo_x`) and the melos
  `libs` category glob (`packages/**` still works).
- Sibling dependencies: every `path: ../anyhoo_x` in package pubspecs is rewritten. Between members of one kit it
  becomes `../models` and similar; to foundation it becomes `../../../foundation/anyhoo_x`; for flat groups it becomes
  `../../<group>/anyhoo_x`. Most packages have several, so this is the largest edit. Same for
  `example_app/pubspec.yaml` and `widgetbook/pubspec.yaml`. Best done by script, from a name-to-directory map.
- `scripts/create_package.sh`: takes a group (and kit name) argument and creates the right folder.
- `docs/toc.json`: the `../packages/...` filepaths must follow the moved folders.
- `.github/tests-config.json`: `"packages": ["packages/*", "tools/*"]` becomes `"packages/**"` style globs that reach
  the kit members, or an explicit list.
- `.github/workflows/firestore_rules.yml`: path filter and two `working-directory` entries for `anyhoo_firestore_rules`.
- Docs that name `packages/anyhoo_x`: `docs/feature-kit-anatomy.md`, `docs/how_to_new_package.md`, `docs/plans/*`, several
  package READMEs, `tools/*/README.md`.

### In consuming repos (`anyhoocentral`, the starter template, generated apps)

Consumers use git dependencies with `path: packages/anyhoo_x` and a pinned `ref`. So:

- Nothing breaks until a consumer bumps `ref` to a commit after the move.
- At that bump, every `path:` must change to `packages/<group>/anyhoo_x` in the same commit as the new `ref`.
- Files affected in `anyhoocentral`: `apps/app/pubspec.yaml`, `widgetbook/pubspec.yaml`,
  `packages/core_models/pubspec.yaml`, `templates/anyhoo_app_starter/{pubspec.yaml,apps/app,widgetbook,packages/core_models}/pubspec.yaml`,
  plus `generatedApp/` (regenerated).
- The generator (`apps/app/lib/app/features/generate_app`) writes these paths into new apps, so it needs the same
  mapping (a package name to group lookup).
- Other apps (HazardPlay and siblings) need the same bump.

Mitigation: `python3 tools/kit_check/kit_paths.py rewrite-consumer <pubspec.yaml>...` (run from a checkout of this repo, or
copy the script) rewrites `path: packages/anyhoo_x` for the kit packages in an app's pubspecs. Run it in the same
commit that bumps `ref` to a commit with the new layout. It is safe to run twice.

## Suggested order

1. Merge this classification, and agree on the judgement calls.
2. Add a CI check that each package under `kits/` meets the kit standard (trio members present as applicable,
   README, rules fragment). This is the real payoff and does not need the move.
3. Move `kits/` only (about 15 packages): clearest group, and it carries the structure that matters.
4. Move the other groups later, only if the flat list is still a problem.
