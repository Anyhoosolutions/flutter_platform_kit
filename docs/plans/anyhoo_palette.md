# Plan: shared palette spec and loadable-state widgets

## Why

- `apps/app/lib/app/main/theme/palette_spec.dart` is 149 lines and byte-identical in anyhoobeam, glimpseandnudge,
  listwhatever, shucked and snapandsavor (0 changed lines). clubstack has no such file; check how it defines its
  palette before deciding whether it can adopt this.
- `common/cubit_helpers/` (clubstack and listwhatever call the folder `shared/`) holds `loadable_state.dart` (16
  lines), `loadable_shimmer.dart` and `state_switcher.dart` (49 lines). `loadable_state` and `loadable_shimmer` are
  identical in the five apps compared; `state_switcher.dart` differs by 4 lines (check whether that is only imports).
- Total roughly 230 lines of copy per app, with no app-specific behaviour.

## What to do

1. Read `palette_spec.dart`. Find out what it is (a spec for building a color scheme from seed colors?). Check how
   each app's theme files use it, and what `anyhoo_design_system` already offers, so you do not duplicate it.
2. Put it in `anyhoo_design_system` if it is only theme material and that package already carries theming; otherwise a
   small new `anyhoo_palette` package. Prefer extending an existing package: fewer pins for apps to manage.
3. Move `LoadableState`, the shimmer and `StateSwitcher` the same way. `anyhoo_shimmer` already exists, so
   `loadable_shimmer` probably belongs there. Check the dependency lists before choosing a package, and do not make
   `anyhoo_shimmer` depend on the design system unless it already does.
4. Keep names and public API exactly as in the apps, so adoption is an import change plus deleting files.
5. Tests: port any existing app tests for these files (search `test/` in the apps). If none, add small ones.
6. Follow-up (separate PR per app): swap imports, delete the copied files, bump the kit ref.

## Out of scope

- Changing any app's colors. Each app keeps its own seed colors and theme variants (`AppThemeVariant` enum).
- Redesigning `StateSwitcher`.
