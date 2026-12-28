# Package classification and layout

Status: draft proposal. Nothing here has been moved yet.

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
| **kits** | `collaboration_{models,functions,flutter}`, `notifications_{models,functions}` + `notifications`, `address_search_{models,functions}` + `address_search` | Baseline + kit standard |
| **foundation** | `core`, `models`, `app_shell`, `router`, `auth`, `firebase`, `logging`, `telemetry`, `remote_config`, `app_check`, `min_version`, `firestore_rules`, `firestore_converters`, `functions_core`, `quota_functions` | Baseline |
| **ui** | `design_system`, `shimmer`, `search_bar`, `map`, `image_selector`, `form_builder`, `form_builder_widgets`, `cubit_helpers`, `extension_methods`, `widget_extension_methods` | Baseline |
| **tools** | `screenshot_kit`, `widgetbook_wrappers` | Baseline |

### Judgement calls (decide before moving)

| Package | Question | Leaning |
|---|---|---|
| `settings` | Has Flutter UI and maybe stored state, but no server side. | foundation, no trio |
| `onboarding` | Same: UI flow, no server side. | kit only if it gains functions or rules; otherwise ui |
| `sharing` | Overlaps with collaboration. Is it a kit or a helper of the collaboration kit? | decide with the collaboration owner |
| `quota_functions` | Server-only, used by `address_search_functions`. | foundation (a backend service) |
| `models` | Shared by auth, core, app_shell. | foundation |

Rule for new packages: if it ships server code or Firestore rules for a user-facing feature, it is a kit. Otherwise
it is foundation, ui or tools.

## Proposed layout

```
packages/
  kits/         collaboration_*, notifications_*, address_search_*
  foundation/   core, models, app_shell, router, auth, firebase, ...
  ui/           design_system, shimmer, search_bar, map, ...
  tools/        screenshot_kit, widgetbook_wrappers
```

Package names do not change, so Dart imports do not change. Only the folders move.

## What a move touches

### In this repo (`flutter_platform_kit`)

- Root `pubspec.yaml`: the `workspace:` list (`packages/anyhoo_x` becomes `packages/<group>/anyhoo_x`) and the melos
  `libs` category glob (`packages/**` still works).
- Sibling dependencies: every `path: ../anyhoo_x` in `packages/*/pubspec.yaml` becomes `../../<group>/anyhoo_x`.
  Most packages have several, so this is the largest edit. Same for `example_app/pubspec.yaml` and `widgetbook/pubspec.yaml`.
- `scripts/create_package.sh`: takes a group argument and creates `packages/<group>/<name>`.
- `scripts/sync_docs.sh`: `PACKAGE_DIRS="packages/*/ tools/*/"` becomes `packages/*/*/ tools/*/`.
- `.github/tests-config.json`: `"packages": ["packages/*", "tools/*"]` becomes `"packages/*/*"`.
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

Mitigation: ship a one-shot script that rewrites `path: packages/anyhoo_x` using a name-to-group map, and run it in
every consumer when bumping `ref`.

## Suggested order

1. Merge this classification, and agree on the judgement calls.
2. Add a CI check that each package under `kits/` meets the kit standard (trio members present as applicable,
   README, rules fragment). This is the real payoff and does not need the move.
3. Move `kits/` only (3 families, 8 packages): fewest consumer edits, clearest group.
4. Move the other groups later, only if the flat list is still a problem.
