import 'package:anyhoo_app_shell/anyhoo_app_shell.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum _Variant { navy, forest }

void main() {
  group('SharedPreferencesThemeSettingsRepository', () {
    Future<SharedPreferencesThemeSettingsRepository<_Variant>> create([
      Map<String, Object> saved = const {},
    ]) async {
      SharedPreferences.setMockInitialValues(saved);
      return SharedPreferencesThemeSettingsRepository.create<_Variant>(
        variants: _Variant.values,
        fallback: _Variant.navy,
      );
    }

    test('loads the fallback and system mode when nothing is saved', () async {
      final repository = await create();

      expect(
        repository.load(),
        const ThemeSettingsState(variant: _Variant.navy),
      );
    });

    test('loads saved values', () async {
      final repository = await create({
        SharedPreferencesThemeSettingsRepository.variantKey: 'forest',
        SharedPreferencesThemeSettingsRepository.modeKey: 'dark',
      });

      expect(
        repository.load(),
        const ThemeSettingsState(
          variant: _Variant.forest,
          mode: ThemeMode.dark,
        ),
      );
    });

    test('falls back when the saved names no longer exist', () async {
      final repository = await create({
        SharedPreferencesThemeSettingsRepository.variantKey: 'renamed',
        SharedPreferencesThemeSettingsRepository.modeKey: 'sepia',
      });

      expect(
        repository.load(),
        const ThemeSettingsState(variant: _Variant.navy),
      );
    });

    test('saves by name', () async {
      final repository = await create();

      await repository.saveVariant(_Variant.forest);
      await repository.saveMode(ThemeMode.light);

      expect(
        repository.load(),
        const ThemeSettingsState(
          variant: _Variant.forest,
          mode: ThemeMode.light,
        ),
      );
    });
  });

  group('ThemeSettingsCubit', () {
    test('starts from the saved settings', () {
      final cubit = ThemeSettingsCubit<_Variant>(
        InMemoryThemeSettingsRepository(
          const ThemeSettingsState(
            variant: _Variant.forest,
            mode: ThemeMode.dark,
          ),
        ),
      );

      expect(
        cubit.state,
        const ThemeSettingsState(
          variant: _Variant.forest,
          mode: ThemeMode.dark,
        ),
      );
    });

    test('emits and saves a changed variant and mode', () async {
      final repository = InMemoryThemeSettingsRepository<_Variant>(
        const ThemeSettingsState(variant: _Variant.navy),
      );
      final cubit = ThemeSettingsCubit<_Variant>(repository);

      await cubit.setVariant(_Variant.forest);
      await cubit.setMode(ThemeMode.dark);

      expect(
        cubit.state,
        const ThemeSettingsState(
          variant: _Variant.forest,
          mode: ThemeMode.dark,
        ),
      );
      expect(repository.state, cubit.state);
    });

    test('does not emit or save when nothing changes', () async {
      final repository = _CountingRepository();
      final cubit = ThemeSettingsCubit<_Variant>(repository);
      final emitted = <ThemeSettingsState<_Variant>>[];
      final subscription = cubit.stream.listen(emitted.add);

      await cubit.setVariant(_Variant.navy);
      await cubit.setMode(ThemeMode.system);
      await Future<void>.delayed(Duration.zero);

      expect(emitted, isEmpty);
      expect(repository.saves, 0);
      await subscription.cancel();
    });
  });
}

class _CountingRepository extends InMemoryThemeSettingsRepository<_Variant> {
  _CountingRepository()
    : super(const ThemeSettingsState(variant: _Variant.navy));

  int saves = 0;

  @override
  Future<void> saveVariant(_Variant variant) {
    saves++;
    return super.saveVariant(variant);
  }

  @override
  Future<void> saveMode(ThemeMode mode) {
    saves++;
    return super.saveMode(mode);
  }
}
