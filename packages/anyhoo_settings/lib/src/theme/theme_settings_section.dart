import 'package:anyhoo_app_shell/anyhoo_app_shell.dart';
import 'package:anyhoo_design_system/anyhoo_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Strings for [ThemeSettingsSection]. All required.
class ThemeSettingsStrings {
  const ThemeSettingsStrings({
    required this.title,
    required this.themeLabel,
    required this.modeLabel,
    required this.modeSystem,
    required this.modeLight,
    required this.modeDark,
  });

  final String title;
  final String themeLabel;
  final String modeLabel;
  final String modeSystem;
  final String modeLight;
  final String modeDark;
}

/// A settings card with a theme dropdown and a light/dark/system dropdown, reading and writing the app's
/// `ThemeSettingsCubit<V>`. [V] is the app's enum of themes; [variantLabel] names each one.
class ThemeSettingsSection<V extends Enum> extends StatelessWidget {
  const ThemeSettingsSection({
    super.key,
    required this.strings,
    required this.variants,
    required this.variantLabel,
  });

  final ThemeSettingsStrings strings;

  /// Usually `AppThemeVariant.values`.
  final List<V> variants;

  final String Function(V variant) variantLabel;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ThemeSettingsCubit<V>, ThemeSettingsState<V>>(
      builder: (context, state) {
        final cubit = context.read<ThemeSettingsCubit<V>>();
        return AnyhooStandardCard(
          title: strings.title,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AnyhooDropdown<V>.single(
                key: const Key('themeVariantDropdown'),
                label: strings.themeLabel,
                value: state.variant,
                options: [
                  for (final variant in variants) AnyhooDropdownOption(value: variant, label: variantLabel(variant)),
                ],
                onChanged: (variant) {
                  if (variant != null) cubit.setVariant(variant);
                },
              ),
              const SizedBox(height: DesignTokens.spacingMd),
              AnyhooDropdown<ThemeMode>.single(
                key: const Key('themeModeDropdown'),
                label: strings.modeLabel,
                value: state.mode,
                options: [
                  AnyhooDropdownOption(value: ThemeMode.system, label: strings.modeSystem, icon: Icons.brightness_auto),
                  AnyhooDropdownOption(value: ThemeMode.light, label: strings.modeLight, icon: Icons.light_mode),
                  AnyhooDropdownOption(value: ThemeMode.dark, label: strings.modeDark, icon: Icons.dark_mode),
                ],
                onChanged: (mode) {
                  if (mode != null) cubit.setMode(mode);
                },
              ),
            ],
          ),
        );
      },
    );
  }
}
