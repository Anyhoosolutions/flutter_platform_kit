import 'package:anyhoo_design_system/anyhoo_design_system.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final pairs = <String, (AppColors, AppColors)>{
    'navy': (AnyhooPalettes.navyLight, AnyhooPalettes.navyDark),
    'forest': (AnyhooPalettes.forestLight, AnyhooPalettes.forestDark),
    'sunset': (AnyhooPalettes.sunsetLight, AnyhooPalettes.sunsetDark),
    'plum': (AnyhooPalettes.plumLight, AnyhooPalettes.plumDark),
  };

  for (final entry in pairs.entries) {
    test('${entry.key} builds a light and a dark theme with its colours', () {
      final (light, dark) = entry.value;

      final lightTheme = AnyhooTheme.light(colors: light);
      final darkTheme = AnyhooTheme.dark(colors: dark);

      expect(lightTheme.extension<AppColors>(), same(light));
      expect(darkTheme.extension<AppColors>(), same(dark));
      expect(lightTheme.scaffoldBackgroundColor, light.surface.scaffoldBackground);
      expect(darkTheme.scaffoldBackgroundColor, dark.surface.scaffoldBackground);
    });
  }

  test('the palettes differ from each other', () {
    final primaries = pairs.values.map((p) => p.$1.accent.primaryFixed).toSet();
    expect(primaries, hasLength(pairs.length));
  });

  test('withMenuStyling paints menus with the card surface and keeps the rest of the theme', () {
    final colors = AnyhooPalettes.forestLight;
    final base = AnyhooTheme.light(colors: colors);

    final styled = AnyhooTheme.withMenuStyling(base, colors);

    expect(styled.popupMenuTheme.color, colors.surface.containerLow);
    expect(styled.menuTheme.style?.backgroundColor?.resolve({}), colors.surface.containerLow);
    expect(styled.scaffoldBackgroundColor, base.scaffoldBackgroundColor);
    expect(styled.extension<AppColors>(), same(colors));
  });
}
