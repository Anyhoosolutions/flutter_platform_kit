import 'dart:async';

import 'package:anyhoo_sharing/anyhoo_sharing.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeSource implements ShareIntentSource {
  _FakeSource({this.initialFiles = const []});

  final List<SharedMediaFile> initialFiles;
  final controller = StreamController<List<SharedMediaFile>>.broadcast();
  var resetCalled = false;

  @override
  Stream<List<SharedMediaFile>> get stream => controller.stream;

  @override
  Future<List<SharedMediaFile>> initial() async => initialFiles;

  @override
  void reset() => resetCalled = true;
}

SharedMediaFile _share(String path) =>
    SharedMediaFile(path: path, type: SharedMediaType.text);

void main() {
  late List<List<SharedMediaFile>> received;

  Widget app(ShareIntentSource source, {bool enabled = true}) =>
      ShareIntentListener(
        source: source,
        enabled: enabled,
        onShared: received.add,
        child: const SizedBox(),
      );

  setUp(() => received = []);

  testWidgets('reports a share that arrives while the app is running', (
    tester,
  ) async {
    final source = _FakeSource();
    await tester.pumpWidget(app(source));

    source.controller.add([_share('https://a.b/1')]);
    await tester.pump();

    expect(received.single.single.path, 'https://a.b/1');
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets(
    'reports the share the app was opened with and tells the platform it is handled',
    (tester) async {
      final source = _FakeSource(initialFiles: [_share('https://a.b/open')]);

      await tester.pumpWidget(app(source));
      await tester.pump();

      expect(received.single.single.path, 'https://a.b/open');
      expect(source.resetCalled, isTrue);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 3));
    },
  );

  testWidgets(
    'reports the same share only once within two seconds, and again after',
    (tester) async {
      final source = _FakeSource();
      await tester.pumpWidget(app(source));

      source.controller.add([_share('https://a.b/1')]);
      await tester.pump();
      source.controller.add([_share('https://a.b/1')]);
      await tester.pump();
      expect(received, hasLength(1));

      await tester.pump(const Duration(seconds: 3));
      source.controller.add([_share('https://a.b/1')]);
      await tester.pump();
      expect(received, hasLength(2));
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 3));
    },
  );

  testWidgets('ignores an empty share', (tester) async {
    final source = _FakeSource();
    await tester.pumpWidget(app(source));

    source.controller.add([]);
    await tester.pump();

    expect(received, isEmpty);
  });

  testWidgets('does nothing where there is no share sheet', (tester) async {
    final source = _FakeSource(initialFiles: [_share('https://a.b/open')]);

    await tester.pumpWidget(app(source, enabled: false));
    source.controller.add([_share('https://a.b/1')]);
    await tester.pump();

    expect(received, isEmpty);
    expect(source.resetCalled, isFalse);
  });
}
