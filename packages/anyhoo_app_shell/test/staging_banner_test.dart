import 'package:anyhoo_app_shell/anyhoo_app_shell.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Widget host(Widget child) =>
      Directionality(textDirection: TextDirection.ltr, child: child);

  testWidgets('shows a STAGING ribbon over the child by default', (
    tester,
  ) async {
    await tester.pumpWidget(host(const StagingBanner(child: Text('page'))));

    final banner = tester.widget<Banner>(find.byType(Banner));
    expect(banner.message, 'STAGING');
    expect(banner.location, BannerLocation.bottomStart);
    expect(banner.color, Colors.orange.shade800);
    expect(find.text('page'), findsOneWidget);
  });

  testWidgets('message, location and color can be changed', (tester) async {
    await tester.pumpWidget(
      host(
        const StagingBanner(
          message: 'TEST',
          location: BannerLocation.topEnd,
          color: Colors.purple,
          child: Text('page'),
        ),
      ),
    );

    final banner = tester.widget<Banner>(find.byType(Banner));
    expect(banner.message, 'TEST');
    expect(banner.location, BannerLocation.topEnd);
    expect(banner.color, Colors.purple);
  });

  testWidgets('the ribbon stays inside the safe area, the page does not', (
    tester,
  ) async {
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(padding: EdgeInsets.only(top: 24)),
        child: host(
          const StagingBanner(
            location: BannerLocation.topEnd,
            child: SizedBox.expand(key: Key('page')),
          ),
        ),
      ),
    );

    expect(tester.getTopLeft(find.byKey(const Key('page'))).dy, 0);
    expect(tester.getTopLeft(find.byType(Banner)).dy, 24);
  });
}
