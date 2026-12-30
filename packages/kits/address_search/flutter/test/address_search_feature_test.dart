import 'package:anyhoo_address_search/anyhoo_address_search.dart';
import 'package:anyhoo_app_shell/anyhoo_app_shell.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

Future<String?> _token() async => 'token';

/// What the shell does with a feature's repositories.
Future<GeocodingRepository> _repositoryOf(WidgetTester tester, AnyhooFeature feature) async {
  late GeocodingRepository found;
  await tester.pumpWidget(
    MultiRepositoryProvider(
      providers: feature.repositories(),
      child: Builder(
        builder: (context) {
          found = context.read<GeocodingRepository>();
          return const SizedBox();
        },
      ),
    ),
  );
  return found;
}

void main() {
  group('AddressSearchFeature', () {
    testWidgets('fake provides the fake repository, and keeps it when the providers are rebuilt', (tester) async {
      final feature = AddressSearchFeature(fake: true);

      final first = await _repositoryOf(tester, feature);
      await tester.pumpWidget(const SizedBox());
      final second = await _repositoryOf(tester, feature);

      expect(first, isA<FakeGeocodingRepository>());
      expect(second, same(first));
    });

    testWidgets('points at the emulator function when it uses the emulator', (tester) async {
      final feature = AddressSearchFeature(
        idToken: _token,
        useEmulator: true,
        emulatorProjectId: 'demo-myapp',
        emulatorPort: 5001,
      );

      final repository = await _repositoryOf(tester, feature) as HttpGeocodingRepository;

      expect(repository.endpoint, Uri.parse('http://127.0.0.1:5001/demo-myapp/us-central1/search-addresses'));
    });

    testWidgets('points at the deployed function otherwise', (tester) async {
      final feature = AddressSearchFeature(idToken: _token, deployedUrl: 'https://search-addresses-abc-uc.a.run.app');

      final repository = await _repositoryOf(tester, feature) as HttpGeocodingRepository;

      expect(repository.endpoint, Uri.parse('https://search-addresses-abc-uc.a.run.app'));
    });

    testWidgets('has no URL for a deployed build that is not configured', (tester) async {
      final feature = AddressSearchFeature(idToken: _token);

      final repository = await _repositoryOf(tester, feature) as HttpGeocodingRepository;

      expect(repository.endpoint, isNull);
    });

    testWidgets('uses the repository the app gives it, from a context below the app providers', (tester) async {
      final custom = FakeGeocodingRepository(delay: Duration.zero);
      final feature = AddressSearchFeature(repositoryOf: (context) => custom);

      expect(await _repositoryOf(tester, feature), same(custom));
    });

    test('asks for an ID token unless it is fake', () {
      expect(() => AddressSearchFeature(), throwsAssertionError);
    });

    test('asks for the emulator project and port when it uses the emulator', () {
      expect(() => AddressSearchFeature(idToken: _token, useEmulator: true), throwsAssertionError);
    });

    test('adds no cubits or pages: the app opens the sheet itself', () {
      final feature = AddressSearchFeature(fake: true);

      expect(feature.routes(), isEmpty);
      expect(feature.repositories(), hasLength(1));
    });
  });
}
