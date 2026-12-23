import 'package:anyhoo_app_shell/src/theme/theme_settings_repository.dart';
import 'package:anyhoo_app_shell/src/theme/theme_settings_state.dart';
import 'package:bloc/bloc.dart';
import 'package:flutter/material.dart';

/// Holds the chosen theme and light/dark mode, and saves every change.
///
/// Starts from the saved values, so the first frame already uses the right theme.
///
/// [ThemeVariant] is the app's own enum listing its themes (its palettes), for
/// example `enum AppThemeVariant { ocean, forest }`.
class ThemeSettingsCubit<ThemeVariant extends Enum>
    extends Cubit<ThemeSettingsState<ThemeVariant>> {
  ThemeSettingsCubit(this._repository) : super(_repository.load());

  final ThemeSettingsRepository<ThemeVariant> _repository;

  Future<void> setVariant(ThemeVariant variant) async {
    if (variant == state.variant) return;
    emit(state.copyWith(variant: variant));
    await _repository.saveVariant(variant);
  }

  Future<void> setMode(ThemeMode mode) async {
    if (mode == state.mode) return;
    emit(state.copyWith(mode: mode));
    await _repository.saveMode(mode);
  }
}
