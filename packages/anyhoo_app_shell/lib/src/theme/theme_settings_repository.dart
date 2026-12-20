import 'package:anyhoo_app_shell/src/theme/theme_settings_state.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Loads and saves the chosen theme and light/dark mode.
abstract interface class ThemeSettingsRepository<V extends Enum> {
  ThemeSettingsState<V> load();

  Future<void> saveVariant(V variant);

  Future<void> saveMode(ThemeMode mode);
}

/// Saves theme settings on the device, so they survive app restarts.
///
/// The variant is saved by its enum [Enum.name], so renaming a value resets
/// users who picked it to [fallback]. Reordering or adding values is safe.
class SharedPreferencesThemeSettingsRepository<V extends Enum> implements ThemeSettingsRepository<V> {
  SharedPreferencesThemeSettingsRepository(this._prefs, {required this.variants, required this.fallback});

  static const variantKey = 'theme_settings.variant';
  static const modeKey = 'theme_settings.mode';

  final SharedPreferences _prefs;

  /// Every value of the app's theme enum, usually `AppThemeVariant.values`.
  final List<V> variants;

  /// Used when nothing is saved or the saved name no longer exists.
  final V fallback;

  static Future<SharedPreferencesThemeSettingsRepository<V>> create<V extends Enum>({
    required List<V> variants,
    required V fallback,
  }) async => SharedPreferencesThemeSettingsRepository<V>(
    await SharedPreferences.getInstance(),
    variants: variants,
    fallback: fallback,
  );

  @override
  ThemeSettingsState<V> load() {
    final variantName = _prefs.getString(variantKey);
    final modeName = _prefs.getString(modeKey);
    return ThemeSettingsState<V>(
      variant: variants.firstWhere((variant) => variant.name == variantName, orElse: () => fallback),
      mode: ThemeMode.values.firstWhere((mode) => mode.name == modeName, orElse: () => ThemeMode.system),
    );
  }

  @override
  Future<void> saveVariant(V variant) => _prefs.setString(variantKey, variant.name);

  @override
  Future<void> saveMode(ThemeMode mode) => _prefs.setString(modeKey, mode.name);
}

/// Keeps theme settings in memory only. For tests and goldens.
class InMemoryThemeSettingsRepository<V extends Enum> implements ThemeSettingsRepository<V> {
  InMemoryThemeSettingsRepository(this.state);

  ThemeSettingsState<V> state;

  @override
  ThemeSettingsState<V> load() => state;

  @override
  Future<void> saveVariant(V variant) async => state = state.copyWith(variant: variant);

  @override
  Future<void> saveMode(ThemeMode mode) async => state = state.copyWith(mode: mode);
}
