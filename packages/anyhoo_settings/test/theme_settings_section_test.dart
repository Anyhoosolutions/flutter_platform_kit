import 'package:anyhoo_app_shell/anyhoo_app_shell.dart';
import 'package:anyhoo_design_system/anyhoo_design_system.dart';
import 'package:anyhoo_settings/anyhoo_settings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

enum _Variant { navy, forest }

class _MemoryRepository implements ThemeSettingsRepository<_Variant> {
  ThemeSettingsState<_Variant> saved = const ThemeSettingsState(variant: _Variant.navy);

  @override
  ThemeSettingsState<_Variant> load() => saved;

  @override
  Future<void> saveVariant(_Variant variant) async => saved = saved.copyWith(variant: variant);

  @override
  Future<void> saveMode(ThemeMode mode) async => saved = saved.copyWith(mode: mode);
}

void main() {
  testWidgets('shows the saved theme and mode, and changing them saves', (tester) async {
    final repository = _MemoryRepository();
    final cubit = ThemeSettingsCubit<_Variant>(repository);
    addTearDown(cubit.close);

    await tester.pumpWidget(
      MaterialApp(
        theme: AnyhooTheme.light(),
        home: Scaffold(
          body: BlocProvider.value(
            value: cubit,
            child: ThemeSettingsSection<_Variant>(
              strings: const ThemeSettingsStrings(
                title: 'Appearance',
                themeLabel: 'Theme',
                modeLabel: 'Mode',
                modeSystem: 'System',
                modeLight: 'Light',
                modeDark: 'Dark',
              ),
              variants: _Variant.values,
              variantLabel: (variant) => variant == _Variant.navy ? 'Navy' : 'Forest',
            ),
          ),
        ),
      ),
    );

    expect(find.text('Appearance'), findsOneWidget);
    expect(find.byKey(const Key('themeVariantDropdown')), findsOneWidget);
    expect(find.byKey(const Key('themeModeDropdown')), findsOneWidget);
    expect(find.text('Navy'), findsWidgets);

    await cubit.setVariant(_Variant.forest);
    await tester.pump();

    expect(repository.saved.variant, _Variant.forest);
    expect(find.text('Forest'), findsWidgets);
  });
}
