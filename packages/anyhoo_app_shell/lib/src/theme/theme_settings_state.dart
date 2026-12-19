import 'package:flutter/material.dart';

/// The chosen theme variant and light/dark mode.
///
/// [V] is the app's own enum of themes (its palettes).
@immutable
class ThemeSettingsState<V extends Enum> {
  const ThemeSettingsState({required this.variant, this.mode = ThemeMode.system});

  final V variant;
  final ThemeMode mode;

  ThemeSettingsState<V> copyWith({V? variant, ThemeMode? mode}) =>
      ThemeSettingsState<V>(variant: variant ?? this.variant, mode: mode ?? this.mode);

  @override
  bool operator ==(Object other) => other is ThemeSettingsState<V> && other.variant == variant && other.mode == mode;

  @override
  int get hashCode => Object.hash(variant, mode);
}
