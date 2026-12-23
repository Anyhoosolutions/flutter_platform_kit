import 'dart:async';

import 'package:anyhoo_app_shell/anyhoo_app_shell.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _Tracker with IncomingUrlTracker {}

void main() {
  group('StreamRefreshListenable', () {
    test('notifies on every emission and stops after dispose', () async {
      final controller = StreamController<int>.broadcast();
      final refresh = StreamRefreshListenable(controller.stream);
      var count = 0;
      refresh.addListener(() => count++);

      controller
        ..add(1)
        ..add(2);
      await Future<void>.delayed(Duration.zero);
      expect(count, 2);

      refresh.dispose();
      expect(controller.hasListener, isFalse);
      await controller.close();
    });
  });

  group('IncomingUrlTracker', () {
    test('has nothing before any URL', () {
      final tracker = _Tracker();
      expect(tracker.incomingFresh, isFalse);
      expect(tracker.takeIncoming(), isNull);
    });

    test('keeps the first URL until it is taken', () {
      final tracker = _Tracker()
        ..trackIncoming(Uri.parse('https://app.test/invite/abc?x=1'))
        ..trackIncoming(Uri.parse('/home'));

      expect(tracker.incomingUrl, '/invite/abc?x=1');
      expect(tracker.takeIncoming(), '/invite/abc?x=1');
      expect(tracker.incomingFresh, isFalse);
      expect(tracker.takeIncoming(), isNull);
    });

    test('tracks a new URL after the previous one was taken', () {
      final tracker = _Tracker()..trackIncoming(Uri.parse('/a'));
      tracker.takeIncoming();
      tracker.trackIncoming(Uri.parse('/b'));

      expect(tracker.takeIncoming(), '/b');
    });

    test('an empty path becomes /', () {
      expect(IncomingUrlTracker.inAppLocation(Uri.parse('')), '/');
    });
  });

  group('page transitions', () {
    testWidgets('InstantPage and SlidePage show their child', (tester) async {
      final navigator = GlobalKey<NavigatorState>();
      await tester.pumpWidget(
        MaterialApp(
          navigatorKey: navigator,
          home: Navigator(
            pages: [
              InstantPage<void>(
                key: const ValueKey('a'),
                child: const Text('instant'),
              ),
              SlidePage<void>(
                key: const ValueKey('b'),
                child: opaqueShellBody(const Text('slide')),
              ),
            ],
            onDidRemovePage: (_) {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('slide'), findsOneWidget);
    });
  });
}
