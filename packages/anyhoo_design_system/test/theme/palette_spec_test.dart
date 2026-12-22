import 'package:anyhoo_design_system/anyhoo_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

PaletteSpec _spec({Brightness brightness = Brightness.light}) => PaletteSpec(
  brightness: brightness,
  background: const Color(0xFFFFFFFF),
  backgroundLow: const Color(0xFFF5F5F5),
  containerLowest: const Color(0xFFFAFAFA),
  containerLow: const Color(0xFFEEEEEE),
  containerHigh: const Color(0xFFDDDDDD),
  containerHighest: const Color(0xFFCCCCCC),
  text: const Color(0xFF111111),
  textMuted: const Color(0xFF666666),
  outline: const Color(0xFFBBBBBB),
  primary: const Color(0xFF0066CC),
  onPrimary: const Color(0xFFFFFFFF),
  primaryContainer: const Color(0xFFD0E4FF),
  onPrimaryContainer: const Color(0xFF001D36),
  inversePrimary: const Color(0xFF9ECAFF),
  secondaryContainer: const Color(0xFFDDE3EA),
  onSecondaryContainer: const Color(0xFF111C26),
  barBackground: const Color(0xFFF0F0F0),
);

void main() {
  test('toAppColors maps the spec colours onto the AppColors groups', () {
    final spec = _spec();
    final colors = spec.toAppColors();

    expect(colors.surface.scaffoldBackground, spec.background);
    expect(colors.surface.primaryText, spec.text);
    expect(colors.surface.inverseSurface, spec.text);
    expect(colors.accent.primaryFixed, spec.primary);
    expect(colors.appBar.topBarBackground, spec.barBackground);
    expect(colors.shimmer.baseColor, spec.containerHigh);
    expect(colors.shimmer.highlightColor, spec.containerLow);
    expect(colors.controls.switchColors.button, spec.primary);
    expect(colors.status.error, const Color(0xFFDC2626));
  });

  test('headline uses primary in light and inversePrimary in dark', () {
    expect(_spec().toAppColors().accent.headline, const Color(0xFF0066CC));
    expect(
      _spec(brightness: Brightness.dark).toAppColors().accent.headline,
      const Color(0xFF9ECAFF),
    );
  });

  test('error container is stronger in dark than in light', () {
    final light = _spec().toAppColors().status.errorContainer;
    final dark = _spec(brightness: Brightness.dark)
        .toAppColors()
        .status
        .errorContainer;
    expect(dark, isNot(light));
  });
}
