import 'package:flutter/material.dart';

import '../tokens/design_tokens.dart';
import 'colors/app_colors.dart';
import 'colors/default_app_colors.dart';

/// Configurable ThemeData factory for Anyhoo applications.
class AnyhooTheme {
  static ThemeData light({AppColors? colors, List<ThemeExtension>? extraExtensions}) {
    return _build(brightness: Brightness.light, colors: colors ?? lightNavyAppColors, extraExtensions: extraExtensions);
  }

  static ThemeData dark({AppColors? colors, List<ThemeExtension>? extraExtensions}) {
    return _build(brightness: Brightness.dark, colors: colors ?? darkNavyAppColors, extraExtensions: extraExtensions);
  }

  /// Styles popup menus, dropdown overlays and menu anchors with the card surface, a hairline border and rounded
  /// corners instead of Material grey. Pass the result of [light] or [dark], and the same [colors].
  static ThemeData withMenuStyling(ThemeData base, AppColors colors) {
    final background = colors.surface.containerLow;
    final textStyle = TextStyle(fontSize: 14, color: colors.surface.primaryText);
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(8),
      side: BorderSide(color: colors.surface.outline),
    );
    final menuStyle = MenuStyle(
      backgroundColor: WidgetStatePropertyAll(background),
      surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
      elevation: const WidgetStatePropertyAll(8),
      shape: WidgetStatePropertyAll(shape),
    );

    return base.copyWith(
      popupMenuTheme: PopupMenuThemeData(
        color: background,
        surfaceTintColor: Colors.transparent,
        elevation: 8,
        shape: shape,
        textStyle: textStyle,
        labelTextStyle: WidgetStatePropertyAll(textStyle),
      ),
      dropdownMenuTheme: DropdownMenuThemeData(textStyle: textStyle, menuStyle: menuStyle),
      menuTheme: MenuThemeData(style: menuStyle),
      menuButtonTheme: MenuButtonThemeData(
        style: ButtonStyle(foregroundColor: WidgetStatePropertyAll(colors.surface.primaryText)),
      ),
    );
  }

  static ThemeData _build({
    required Brightness brightness,
    required AppColors colors,
    List<ThemeExtension>? extraExtensions,
  }) {
    final surface = colors.surface;
    final accent = colors.accent;
    final controls = colors.controls;

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      scaffoldBackgroundColor: surface.scaffoldBackground,
      extensions: [colors, ...?extraExtensions],
      cardTheme: CardThemeData(
        color: controls.cardColors.background,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(DesignTokens.radiusLg),
          side: BorderSide(color: controls.cardColors.borderColor!),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: accent.primaryFixed,
          foregroundColor: accent.onPrimaryFixed,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(DesignTokens.radiusLg)),
          padding: const EdgeInsets.symmetric(vertical: DesignTokens.spacingMd, horizontal: DesignTokens.spacingLg),
        ),
      ),
    );
  }
}
