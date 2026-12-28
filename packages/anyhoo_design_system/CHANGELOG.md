## 0.0.7

* Added `AnyhooShimmer` and `AnyhooShimmerLoading`: wrap a page or section once, then wrap each placeholder in
  `AnyhooShimmerLoading` so they shimmer in sync. Uses the theme's `ShimmerColors` (so it follows dark mode). Replaces
  the deprecated `anyhoo_shimmer` package; `AnyhooSkeleton` remains for a single standalone block.

## 0.0.6

* Added `AnyhooPalettes`: the navy, forest, sunset and plum palettes (light and dark) that apps were copying.
  Each app keeps its own theme enum and picks from these, plus any palette only it uses.
* Added `AnyhooTheme.withMenuStyling`: card-coloured popup menus, dropdown overlays and menu anchors with a hairline border.

## 0.0.5

* Added `PaletteSpec`: build a full `AppColors` from about twenty colours with
  `toAppColors()`. Moved from the copy each app kept in `theme/palette_spec.dart`.

## 0.0.4

* `AnyhooTopBar` left-aligns its title and subtitle by default. Pass
  `leftAlignTitle: false` for the previous centered layout.

## 0.0.3

* `AnyhooSearchField` takes `isFilterActive`. Inactive filter icons use
  `surface.secondaryText`; active ones keep `accent.primaryFixed`.

## 0.0.2

* Added `AnyhooDropdown` (`.single` / `.multi`) with optional add-new footer,
  search, grouped options, and per-option icons.
* Moved `AnyhooMultiSelect` (and section / style / value-display types) from
  `anyhoo_form_builder_widgets` into the design-system form widgets.

## 0.0.1

* TODO: Describe initial release.
