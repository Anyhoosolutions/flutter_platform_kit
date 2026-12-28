import 'package:anyhoo_design_system/anyhoo_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _app(Widget child) => MaterialApp(
  theme: AnyhooTheme.light(),
  home: Scaffold(body: child),
);

const _block = SizedBox(width: 100, height: 20, child: ColoredBox(color: Colors.grey));

void main() {
  testWidgets('loading descendants are painted through a shader mask while shimmering', (tester) async {
    await tester.pumpWidget(_app(const AnyhooShimmer(child: AnyhooShimmerLoading(isLoading: true, child: _block))));
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.descendant(of: find.byType(AnyhooShimmerLoading), matching: find.byType(ShaderMask)), findsOneWidget);
  });

  testWidgets('shows the child as is when isLoading is false', (tester) async {
    await tester.pumpWidget(_app(const AnyhooShimmer(child: AnyhooShimmerLoading(isLoading: false, child: _block))));
    await tester.pump();

    expect(find.byType(ShaderMask), findsNothing);
    expect(find.byWidget(_block), findsOneWidget);
  });

  testWidgets('shows the child as is when there is no AnyhooShimmer above', (tester) async {
    await tester.pumpWidget(_app(const AnyhooShimmerLoading(isLoading: true, child: _block)));

    expect(find.byType(ShaderMask), findsNothing);
    expect(find.byWidget(_block), findsOneWidget);
  });

  testWidgets('enabled false stops the animation, true restarts it', (tester) async {
    Widget build(bool enabled) => _app(
      AnyhooShimmer(
        enabled: enabled,
        child: const AnyhooShimmerLoading(isLoading: true, child: _block),
      ),
    );

    await tester.pumpWidget(build(false));
    await tester.pump(const Duration(milliseconds: 300));
    final state = tester.state<AnyhooShimmerState>(find.byType(AnyhooShimmer));
    expect(tester.hasRunningAnimations, isFalse);

    await tester.pumpWidget(build(true));
    expect(tester.hasRunningAnimations, isTrue);
    expect(state.mounted, isTrue);
  });
}
