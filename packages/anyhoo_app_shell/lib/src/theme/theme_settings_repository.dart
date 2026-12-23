import 'package:anyhoo_app_shell/src/theme/theme_settings_state.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Loads and saves the chosen theme and light/dark mode.
///
/// [ThemeVariant] is the app's own enum listing its themes (its palettes), for
/// example `enum AppThemeVariant { ocean, forest }`.
abstract interface class ThemeSettingsRepository<ThemeVariant extends Enum> {
  ThemeSettingsState<ThemeVariant> load();

  Future<void> saveVariant(ThemeVariant variant);

  Future<void> saveMode(ThemeMode mode);
}

/// Saves theme settings on the device, so they survive app restarts.
///
/// The variant is saved by its enum [Enum.name], so renaming a value resets
/// users who picked it to [fallback]. Reordering or adding values is safe.
class SharedPreferencesThemeSettingsRepository<ThemeVariant extends Enum>
    implements ThemeSettingsRepository<ThemeVariant> {
  SharedPreferencesThemeSettingsRepository(
    this._prefs, {
    required this.variants,
    required this.fallback,
  });

  static const variantKey = 'theme_settings.variant';
  static const modeKey = 'theme_settings.mode';

  final SharedPreferences _prefs;

  /// Every value of the app's theme enum, usually `AppThemeVariant.values`.
  final List<ThemeVariant> variants;

  /// Used when nothing is saved or the saved name no longer exists.
  final ThemeVariant fallback;

  static Future<SharedPreferencesThemeSettingsRepository<ThemeVariant>>
  create<ThemeVariant extends Enum>({
    required List<ThemeVariant> variants,
    required ThemeVariant fallback,
  }) async => SharedPreferencesThemeSettingsRepository<ThemeVariant>(
    await SharedPreferences.getInstance(),
    variants: variants,
    fallback: fallback,
  );

  @override
  ThemeSettingsState<ThemeVariant> load() {
    final variantName = _prefs.getString(variantKey);
    final modeName = _prefs.getString(modeKey);
    return ThemeSettingsState<ThemeVariant>(
      variant: variants.firstWhere(
        (variant) => variant.name == variantName,
        orElse: () => fallback,
      ),
      mode: ThemeMode.values.firstWhere(
        (mode) => mode.name == modeName,
        orElse: () => ThemeMode.system,
      ),
    );
  }

  @override
  Future<void> saveVariant(ThemeVariant variant) =>
      _prefs.setString(variantKey, variant.name);

  @override
  Future<void> saveMode(ThemeMode mode) => _prefs.setString(modeKey, mode.name);
}

/// Keeps theme settings in memory only. For tests and goldens.
class InMemoryThemeSettingsRepository<ThemeVariant extends Enum>
    implements ThemeSettingsRepository<ThemeVariant> {
  InMemoryThemeSettingsRepository(this.state);

  ThemeSettingsState<ThemeVariant> state;

  @override
  ThemeSettingsState<ThemeVariant> load() => state;

  @override
  Future<void> saveVariant(ThemeVariant variant) async =>
      state = state.copyWith(variant: variant);

  @override
  Future<void> saveMode(ThemeMode mode) async =>
      state = state.copyWith(mode: mode);
}
