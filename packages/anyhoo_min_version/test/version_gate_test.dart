import 'package:anyhoo_min_version/anyhoo_min_version.dart';
import 'package:anyhoo_remote_config/anyhoo_remote_config.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

Future<VersionGateCubit> pumpGate(
  WidgetTester tester,
  Map<String, String> values, {
  Future<bool> Function()? onOpenStore,
}) async {
  final service = FakeAnyhooRemoteConfigService(values: values);
  final cubit = VersionGateCubit(
    service: service,
    currentVersion: '1.0.0',
    platform: MinVersionPlatform.android,
  );
  addTearDown(cubit.close);
  await tester.pumpWidget(
    BlocProvider.value(
      value: cubit,
      child: MaterialApp(
        builder: (context, child) =>
            VersionGate(onOpenStore: onOpenStore, child: child!),
        home: const Scaffold(body: Text('the app')),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return cubit;
}

void main() {
  testWidgets('shows the app when allowed', (tester) async {
    await pumpGate(tester, {});
    expect(find.text('the app'), findsOneWidget);
    expect(find.text('Update required'), findsNothing);
  });

  testWidgets(
    'replaces the app when an update is required, and back does nothing',
    (tester) async {
      var opened = 0;
      await pumpGate(
        tester,
        {'min_version': '2.0.0'},
        onOpenStore: () async {
          opened++;
          return true;
        },
      );
      expect(find.text('the app'), findsNothing);
      expect(find.text('Update required'), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Update required'), findsOneWidget);

      await tester.tap(find.text('Update'));
      await tester.pumpAndSettle();
      expect(opened, 1);
    },
  );

  testWidgets('shows an error when the store cannot be opened', (tester) async {
    await pumpGate(tester, {
      'min_version': '2.0.0',
    }, onOpenStore: () async => false);
    await tester.tap(find.text('Update'));
    await tester.pumpAndSettle();
    expect(find.text(const UpdateRequiredStrings().storeError), findsOneWidget);
  });

  testWidgets(
    'shows a dismissible banner above the app when an update is recommended',
    (tester) async {
      await pumpGate(tester, {'recommended_version': '2.0.0'});
      expect(find.text('the app'), findsOneWidget);
      expect(find.text('A new version is available.'), findsOneWidget);

      await tester.tap(find.text('Later'));
      await tester.pumpAndSettle();
      expect(find.text('A new version is available.'), findsNothing);
      expect(find.text('the app'), findsOneWidget);
    },
  );

  testWidgets('lets the user back in when the minimum is lowered', (
    tester,
  ) async {
    final cubit = await pumpGate(tester, {'min_version': '2.0.0'});
    (cubit.service as FakeAnyhooRemoteConfigService).update({});
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('the app'), findsOneWidget);
  });

  testWidgets('long German-sized strings do not overflow', (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 480));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        home: UpdateRequiredPage(
          strings: const UpdateRequiredStrings(
            title: 'Aktualisierung erforderlich, bitte jetzt installieren',
            body: 'Diese Version der Anwendung wird nicht mehr unterstützt. Bitte aktualisieren Sie die Anwendung auf die neueste Version, um sie weiterhin verwenden zu können.',
            button: 'Jetzt im Store aktualisieren',
          ),
          onOpenStore: () {},
        ),
      ),
    );
    expect(tester.takeException(), isNull);
  });
}
