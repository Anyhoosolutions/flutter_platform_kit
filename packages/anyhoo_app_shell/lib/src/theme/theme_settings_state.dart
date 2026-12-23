import 'package:flutter/material.dart';

/// The chosen theme variant and light/dark mode.
///
/// [ThemeVariant] is the app's own enum listing its themes (its palettes), for
/// example `enum AppThemeVariant { ocean, forest }`. Any enum works; the
/// package only needs its values and their names, never what they mean.
@immutable
class ThemeSettingsState<ThemeVariant extends Enum> {
  const ThemeSettingsState({
    required this.variant,
    this.mode = ThemeMode.system,
  });

  final ThemeVariant variant;
  final ThemeMode mode;

  ThemeSettingsState<ThemeVariant> copyWith({
    ThemeVariant? variant,
    ThemeMode? mode,
  }) => ThemeSettingsState<ThemeVariant>(
    variant: variant ?? this.variant,
    mode: mode ?? this.mode,
  );

  @override
  bool operator ==(Object other) =>
      other is ThemeSettingsState<ThemeVariant> &&
      other.variant == variant &&
      other.mode == mode;

  @override
  int get hashCode => Object.hash(variant, mode);
}
