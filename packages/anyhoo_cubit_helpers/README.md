# anyhoo_cubit_helpers

The loading / error / empty / data switch for cubit-driven screens, moved from the `common/cubit_helpers` (or
`shared/`) folder each app copied.

```dart
class ItemsState extends LoadableState<List<Item>> {
  const ItemsState({super.data, super.errorMessage, super.isLoading});
}

StateSwitcher<ItemsCubit, ItemsState, List<Item>>(
  skeleton: const ItemsSkeleton(),
  emptyBuilder: (context, cubit) => const Text('Nothing here yet'),
  successBuilder: (context, items, cubit) => ItemsList(items),
)
```

- `LoadableState<T>`: `data`, `errorMessage`, `isLoading`.
- `StateSwitcher`: shows the skeleton (shimmered) while loading, an `ErrorPage` on error, nothing for null data,
  `emptyBuilder` for an empty list, otherwise `successBuilder`.
- `loadableShimmer(context, child)`: shimmer using the theme's `ShimmerColors`; disabled in `flutter test`.

Adoption: replace the app's `common/cubit_helpers` imports with `package:anyhoo_cubit_helpers/anyhoo_cubit_helpers.dart`
and delete the copied files.
