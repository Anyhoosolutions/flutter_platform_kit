import 'package:anyhoo_design_system/anyhoo_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('tapping a button item calls its onTap and shows its label as tooltip', (tester) async {
    var taps = 0;
    const key = Key('edit');

    await tester.pumpWidget(
      MaterialApp(
        theme: AnyhooTheme.light(),
        home: Scaffold(
          appBar: AnyhooTopBar(
            topBarTitle: 'Title',
            buttonItems: [
              AnyhooTopBarButtonItem(key: key, label: 'Edit', icon: Icons.edit, onTap: () => taps++),
            ],
          ),
        ),
      ),
    );

    await tester.tap(find.byKey(key));
    expect(taps, 1);
    expect(find.byTooltip('Edit'), findsOneWidget);
  });

  Future<double> titleLeft(WidgetTester tester, {bool? leftAlignTitle}) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AnyhooTheme.light(),
        home: Scaffold(
          appBar: leftAlignTitle == null
              ? const AnyhooTopBar(topBarTitle: 'Title')
              : AnyhooTopBar(topBarTitle: 'Title', leftAlignTitle: leftAlignTitle),
        ),
      ),
    );
    return tester.getTopLeft(find.text('Title')).dx;
  }

  testWidgets('the title is left aligned by default and centered when leftAlignTitle is false', (tester) async {
    final byDefault = await titleLeft(tester);
    final left = await titleLeft(tester, leftAlignTitle: true);
    final centered = await titleLeft(tester, leftAlignTitle: false);

    expect(byDefault, left);
    expect(left, DesignTokens.marginMobile);
    expect(centered, greaterThan(left));
  });
}
