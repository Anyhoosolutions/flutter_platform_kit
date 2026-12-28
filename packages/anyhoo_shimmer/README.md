> **Deprecated.** Use `AnyhooShimmer` and `AnyhooShimmerLoading` from `anyhoo_design_system` (0.0.7 or later). They
> work the same way: wrap a page once, wrap each placeholder in `AnyhooShimmerLoading`. For a single standalone
> placeholder block use `AnyhooSkeleton`. To migrate, drop the `anyhoo_shimmer` import; if both packages are imported
> the `AnyhooShimmer` name is ambiguous, so remove this one first.


# anyhoo_shimmer

A package that helps define how shimmer should work for the app.
It has a wrapping widget and then different simple widgets for 
shimmering an image, textbox, etc.