import 'package:flutter/material.dart';

/// The themes an app offers. Part of `AppShellSpec`.
///
/// [ThemeVariant] is the app's own enum listing its themes (its palettes), for
/// example `enum AppThemeVariant { ocean, forest }`.
class const ThemeInfo<ThemeVariant extends Enum>({
  /// Every theme the user can pick, usually `AppThemeVariant.values`.
  required final List<ThemeVariant> variants,

  /// Used when no theme is saved, or the saved one no longer exists.
  required final ThemeVariant fallbackVariant,

  /// The light theme for [variant].
  required final ThemeData Function(ThemeVariant variant) lightTheme,

  /// The dark theme for [variant].
  required final ThemeData Function(ThemeVariant variant) darkTheme,
});
