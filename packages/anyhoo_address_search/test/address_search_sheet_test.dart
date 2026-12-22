import 'package:anyhoo_address_search/anyhoo_address_search.dart';
import 'package:anyhoo_design_system/anyhoo_design_system.dart';
import 'package:anyhoo_address_search_models/anyhoo_address_search_models.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

class _ThrowingRepository implements GeocodingRepository {
  @override
  Future<List<GeocodingResult>> search(String query) async =>
      throw const GeocodingException(GeocodingFailure.userQuota);
}

void main() {
  Future<void> openSheet(
    WidgetTester tester,
    GeocodingRepository repository,
    void Function(GeocodingResult?) onDone,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AnyhooTheme.light(),
        home: RepositoryProvider<GeocodingRepository>.value(
          value: repository,
          child: Builder(
            builder: (context) => TextButton(
              onPressed: () async =>
                  onDone(await AddressSearchSheet.show(context)),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
  }

  testWidgets('searching shows results and tapping one returns it', (
    tester,
  ) async {
    GeocodingResult? picked;
    await openSheet(
      tester,
      FakeGeocodingRepository(delay: Duration.zero),
      (r) => picked = r,
    );

    expect(find.text('Enter an address and tap Search.'), findsOneWidget);
    await tester.enterText(
      find.byKey(AddressSearchKeys.queryField),
      'stockholm',
    );
    await tester.tap(find.byKey(AddressSearchKeys.searchButton));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(AddressSearchKeys.result(0)));
    await tester.pumpAndSettle();

    expect(picked?.displayName, 'Stockholm, Sweden');
  });

  testWidgets('shows the quota message when the user limit is reached', (
    tester,
  ) async {
    await openSheet(tester, _ThrowingRepository(), (_) {});

    await tester.enterText(find.byKey(AddressSearchKeys.queryField), 'x');
    await tester.tap(find.byKey(AddressSearchKeys.searchButton));
    await tester.pumpAndSettle();

    expect(
      find.text("You have reached today's address search limit."),
      findsOneWidget,
    );
  });
}
