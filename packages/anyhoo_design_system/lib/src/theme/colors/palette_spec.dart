import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'controls_colors.dart';

/// The handful of colours that define one light or dark palette.
///
/// [toAppColors] fills in every [AppColors] field from these, so a new theme
/// only needs about twenty colours instead of sixty. If one component needs
/// a different colour, call [AppColors.copyWith] on the result.
class PaletteSpec {
  const PaletteSpec({
    required this.brightness,
    required this.background,
    required this.backgroundLow,
    required this.containerLowest,
    required this.containerLow,
    required this.containerHigh,
    required this.containerHighest,
    required this.text,
    required this.textMuted,
    required this.outline,
    required this.primary,
    required this.onPrimary,
    required this.primaryContainer,
    required this.onPrimaryContainer,
    required this.inversePrimary,
    required this.secondaryContainer,
    required this.onSecondaryContainer,
    required this.barBackground,
    this.error = const Color(0xFFDC2626),
    this.warning = const Color(0xFFD97706),
    this.success = const Color(0xFF059669),
  });

  final Brightness brightness;

  /// Scaffold background.
  final Color background;

  /// Slightly different background for grouped areas.
  final Color backgroundLow;

  final Color containerLowest;
  final Color containerLow;
  final Color containerHigh;
  final Color containerHighest;

  final Color text;
  final Color textMuted;
  final Color outline;

  /// Main brand colour, used for buttons and highlights.
  final Color primary;
  final Color onPrimary;
  final Color primaryContainer;
  final Color onPrimaryContainer;
  final Color inversePrimary;

  final Color secondaryContainer;
  final Color onSecondaryContainer;

  /// Top and bottom bar background.
  final Color barBackground;

  final Color error;
  final Color warning;
  final Color success;

  bool get _isDark => brightness == Brightness.dark;

  AppColors toAppColors() {
    final disabled = Color.alphaBlend(
      primary.withValues(alpha: 0.35),
      background,
    );
    return AppColors(
      surface: SurfaceColors(
        scaffoldBackground: background,
        lowContrastBackground: backgroundLow,
        primaryText: text,
        secondaryText: textMuted,
        containerLowest: containerLowest,
        containerLow: containerLow,
        containerHigh: containerHigh,
        containerHighest: containerHighest,
        outline: outline,
        secondaryContainer: secondaryContainer,
        onSecondaryContainer: onSecondaryContainer,
        inverseSurface: text,
        inverseOnSurface: background,
      ),
      accent: AccentColors(
        primaryFixed: primary,
        onPrimaryFixed: onPrimary,
        primaryDisabled: disabled,
        onPrimaryDisabled: textMuted,
        primaryContainer: primaryContainer,
        onPrimaryContainer: onPrimaryContainer,
        headline: _isDark ? inversePrimary : primary,
        inversePrimary: inversePrimary,
      ),
      status: StatusColors(
        error: error,
        errorContainer: Color.alphaBlend(
          error.withValues(alpha: _isDark ? 0.25 : 0.12),
          background,
        ),
        warning: warning,
        success: success,
      ),
      shimmer: ShimmerColors(
        baseColor: containerHigh,
        highlightColor: containerLow,
      ),
      appBar: AppBarColors(
        topBarBackground: barBackground,
        topBarBorder: outline,
        topBarText: text,
        backButtonColor: textMuted,
        avatarColor: primary,
        bottomBarBackground: barBackground,
        bottomBarIconColors: textMuted,
        bottomBarIndicatorColor: primaryContainer,
        bottomBarBorderColor: outline,
      ),
      controls: ControlsColors(
        switchColors: AnyhooSwitchColors(
          background: containerHighest,
          button: primary,
        ),
        cardColors: ColorSet(
          background: containerLowest,
          foreground: text,
          borderColor: outline,
        ),
        segmentColors: SegmentColors(
          regular: ColorSet(
            background: containerLow,
            foreground: textMuted,
            borderColor: outline,
          ),
          selected: ColorSet(
            background: primary,
            foreground: onPrimary,
            borderColor: primary,
          ),
        ),
        avatarColors: AvatarColors(
          regular: ColorSet(
            background: containerHigh,
            foreground: textMuted,
            borderColor: outline,
          ),
          selected: ColorSet(
            background: primary,
            foreground: onPrimary,
            borderColor: inversePrimary,
          ),
        ),
        chipColors: ChipColors(
          primary: ColorSet(
            background: primaryContainer,
            foreground: onPrimaryContainer,
            borderColor: primary,
          ),
          secondary: ColorSet(
            background: secondaryContainer,
            foreground: onSecondaryContainer,
            borderColor: outline,
          ),
          error: ColorSet(
            background: Color.alphaBlend(
              error.withValues(alpha: 0.15),
              background,
            ),
            foreground: error,
            borderColor: error,
          ),
          warning: ColorSet(
            background: Color.alphaBlend(
              warning.withValues(alpha: 0.15),
              background,
            ),
            foreground: warning,
            borderColor: warning,
          ),
          inactive: ColorSet(
            background: containerLow,
            foreground: textMuted,
            borderColor: outline,
          ),
        ),
      ),
    );
  }
}
