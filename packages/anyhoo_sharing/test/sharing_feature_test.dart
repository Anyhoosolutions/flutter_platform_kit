import 'dart:async';

import 'package:anyhoo_app_shell/anyhoo_app_shell.dart';
import 'package:anyhoo_sharing/anyhoo_sharing.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

class _Source implements ShareIntentSource {
  final controller = StreamController<List<SharedMediaFile>>.broadcast();

  @override
  Stream<List<SharedMediaFile>> get stream => controller.stream;

  @override
  Future<List<SharedMediaFile>> initial() async => const [];

  @override
  void reset() {}
}

/// The smallest router config there is, with a type of its own so the feature's cast can be seen.
class _Router extends RouterConfig<Object> {
  _Router()
    : super(
        routeInformationProvider: PlatformRouteInformationProvider(
          initialRouteInformation: RouteInformation(uri: Uri.parse('/')),
        ),
        routeInformationParser: _Parser(),
        routerDelegate: _Delegate(),
      );
}

class _Parser extends RouteInformationParser<Object> {
  @override
  Future<Object> parseRouteInformation(RouteInformation routeInformation) async => routeInformation.uri;
}

class _Delegate extends RouterDelegate<Object> with ChangeNotifier {
  @override
  Widget build(BuildContext context) => const SizedBox();

  @override
  Future<void> setNewRoutePath(Object configuration) async {}

  @override
  Future<bool> popRoute() async => false;
}

Future<String?> _token() async => 'token';

void main() {
  /// What the shell does with a feature: the outer wrapper, the providers, then the page.
  Widget shell(AnyhooFeature feature, _Router router, {Widget? page}) {
    return Builder(
      builder: (context) => feature.wrapApp(
        context,
        router,
        MultiRepositoryProvider(
          providers: feature.repositories(),
          child: MaterialApp(home: page ?? const SizedBox()),
        ),
      ),
    );
  }

  Future<SharedContentClient> clientOf(WidgetTester tester, SharingFeature<_Router> feature) async {
    late SharedContentClient found;
    await tester.pumpWidget(
      shell(
        feature,
        _Router(),
        page: Builder(
          builder: (context) {
            found = context.read<SharedContentClient>();
            return const SizedBox();
          },
        ),
      ),
    );
    return found;
  }

  group('SharingFeature', () {
    testWidgets('points the client at the emulator function when it uses the emulator', (tester) async {
      final feature = SharingFeature<_Router>(
        onShared: (router, files) {},
        idToken: _token,
        useEmulator: true,
        emulatorProjectId: 'demo-myapp',
        emulatorPort: 5001,
      );

      final client = await clientOf(tester, feature);

      expect(client.endpoint, Uri.parse('http://127.0.0.1:5001/demo-myapp/us-central1/parse-and-save-shared-content'));
    });

    testWidgets('points the client at the deployed function otherwise', (tester) async {
      final feature = SharingFeature<_Router>(
        onShared: (router, files) {},
        idToken: _token,
        deployedUrl: 'https://parse-and-save-shared-content-abc-uc.a.run.app',
      );

      final client = await clientOf(tester, feature);

      expect(client.endpoint, Uri.parse('https://parse-and-save-shared-content-abc-uc.a.run.app'));
    });

    testWidgets('a deployed build without the URL still starts, and saving says what is missing', (tester) async {
      final feature = SharingFeature<_Router>(onShared: (router, files) {}, idToken: _token);

      final client = await clientOf(tester, feature);
      final result = await tester.runAsync(() => client.save(const SharedContentRequest(url: 'https://a.b')));

      expect(client.endpoint, isNull);
      expect(result?.statusCode, 0);
      expect(result?.body, contains('PARSE_AND_SAVE_SHARED_CONTENT_URL'));
    });

    testWidgets('keeps one client when the providers are rebuilt', (tester) async {
      final feature = SharingFeature<_Router>(onShared: (router, files) {}, idToken: _token);

      final first = await clientOf(tester, feature);
      await tester.pumpWidget(const SizedBox());
      final second = await clientOf(tester, feature);

      expect(second, same(first));
    });

    testWidgets('uses the client the app gives it', (tester) async {
      final custom = SharedContentClient(endpoint: Uri.parse('https://a.b'), idToken: _token);
      final feature = SharingFeature<_Router>(
        onShared: (router, files) {},
        idToken: _token,
        clientOf: (context) => custom,
      );

      expect(await clientOf(tester, feature), same(custom));
    });

    testWidgets('gives onShared the app\'s router and the shared items, and keeps the app below it', (tester) async {
      final source = _Source();
      final router = _Router();
      _Router? gotRouter;
      List<SharedMediaFile>? gotFiles;
      final feature = SharingFeature<_Router>(
        source: source,
        idToken: _token,
        onShared: (router, files) {
          gotRouter = router;
          gotFiles = files;
        },
      );

      await tester.pumpWidget(shell(feature, router, page: const Text('the app', textDirection: TextDirection.ltr)));
      source.controller.add([SharedMediaFile(path: 'https://a.b/1', type: SharedMediaType.text)]);
      await tester.pump();

      expect(find.text('the app'), findsOneWidget);
      expect(gotRouter, same(router));
      expect(gotFiles?.single.path, 'https://a.b/1');
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 3));
    });

    test('asks for the emulator project and port when it uses the emulator', () {
      expect(
        () => SharingFeature<_Router>(onShared: (router, files) {}, idToken: _token, useEmulator: true),
        throwsAssertionError,
      );
    });

    test('adds no pages: the app shows its own for a share', () {
      expect(SharingFeature<_Router>(onShared: (router, files) {}, idToken: _token).routes(), isEmpty);
    });
  });
}
