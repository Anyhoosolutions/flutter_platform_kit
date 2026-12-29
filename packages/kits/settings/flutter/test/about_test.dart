import 'package:anyhoo_design_system/anyhoo_design_system.dart';
import 'package:anyhoo_settings/anyhoo_settings.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _app = BuildInfo(
  version: '1.2.3',
  buildDate: '2026-12-01T10:00:00Z',
  commitHash: 'abcdef1234567890',
  branch: 'main',
);

const _aboutStrings = AboutStrings(
  header: 'About',
  versionLabel: 'Version',
  buildDateLabel: 'Build date',
  licenses: 'Licenses',
  debugTools: 'Debug tools',
  debugUnlocked: 'Debug tools unlocked',
  debugUnavailable: 'Debug tools are not available',
);

const _debugStrings = DebugStrings(
  title: 'Debug',
  versionLabel: 'Version',
  commitHashLabel: 'Commit hash',
  branchLabel: 'Branch',
  backendTitle: 'Backend',
  backendLoading: 'Checking the backend…',
  backendUnavailable: 'Could not reach the backend.',
  backendNotConfigured: 'No backend address.',
  backendSameCommit: 'Same commit as the app',
  backendOtherCommit: 'Another commit than the app',
  copyDebugInfo: 'Copy debug info',
  copied: 'Copied',
);

Future<void> _pump(WidgetTester tester, Widget page) => tester.pumpWidget(
  MaterialApp(
    theme: AnyhooTheme.light(),
    home: Scaffold(body: page),
  ),
);

Future<void> _tapVersion(WidgetTester tester, int times) async {
  for (var i = 0; i < times; i++) {
    await tester.tap(find.byKey(const Key('about-version')));
    await tester.pump();
  }
}

void main() {
  licensesAndHeaderTests();
  group('build info', () {
    test('short commit is seven characters', () {
      expect(_app.commitHashShort, 'abcdef1');
    });

    test('an unstamped commit never counts as the same', () {
      const unstamped = BuildInfo(version: '1', commitHash: unstampedValue);
      expect(sameCommit(unstamped, unstamped), isFalse);
      expect(sameCommit(_app, _app), isTrue);
    });

    test('a build date that is not a date is shown as is', () {
      expect(formatBuildDate('AUTO_GENERATED'), 'AUTO_GENERATED');
    });

    test('debug info text has the app and, when known, the backend', () {
      const backend = BuildInfo(version: '9', commitHash: 'ffff');
      final text = debugInfoText(_app, backend: backend);
      expect(text, contains('App'));
      expect(text, contains('commit: abcdef1234567890'));
      expect(text, contains('Backend'));
      expect(text, contains('version: 9'));
      expect(debugInfoText(_app), isNot(contains('Backend')));
    });
  });

  group('about page debug entry', () {
    testWidgets('shows version and build date, and no debug entry by default', (tester) async {
      await _pump(tester, AboutPage(strings: _aboutStrings, build: _app, onOpenDebug: () {}));

      expect(find.text('1.2.3'), findsOneWidget);
      expect(find.byKey(const Key('about-licenses')), findsOneWidget);
      expect(find.byKey(const Key('about-debug')), findsNothing);
    });

    testWidgets('seven taps unlock it when the flag allows', (tester) async {
      await _pump(tester, AboutPage(strings: _aboutStrings, build: _app, debugAvailable: true, onOpenDebug: () {}));

      await _tapVersion(tester, 6);
      expect(find.byKey(const Key('about-debug')), findsNothing);

      await _tapVersion(tester, 1);
      expect(find.byKey(const Key('about-debug')), findsOneWidget);
      expect(find.text('Debug tools unlocked'), findsOneWidget);
    });

    testWidgets('seven taps say it is not available when the flag is off', (tester) async {
      await _pump(tester, AboutPage(strings: _aboutStrings, build: _app, onOpenDebug: () {}));

      await _tapVersion(tester, 6);
      expect(find.text('Debug tools are not available'), findsNothing);

      await _tapVersion(tester, 1);
      expect(find.text('Debug tools are not available'), findsOneWidget);
      expect(find.byKey(const Key('about-debug')), findsNothing);
    });

    testWidgets('debug builds show it without taps', (tester) async {
      await _pump(tester, AboutPage(strings: _aboutStrings, build: _app, alwaysShowDebug: true, onOpenDebug: () {}));

      expect(find.byKey(const Key('about-debug')), findsOneWidget);
    });

    testWidgets('no entry without somewhere to go', (tester) async {
      await _pump(tester, const AboutPage(strings: _aboutStrings, build: _app, alwaysShowDebug: true));

      expect(find.byKey(const Key('about-debug')), findsNothing);
    });

    testWidgets('the entry opens the debug page', (tester) async {
      var opened = 0;
      await _pump(
        tester,
        AboutPage(strings: _aboutStrings, build: _app, alwaysShowDebug: true, onOpenDebug: () => opened++),
      );

      await tester.tap(find.byKey(const Key('about-debug')));

      expect(opened, 1);
    });
  });

  group('debug page backend', () {
    testWidgets('shows the backend and whether it is the same commit', (tester) async {
      await _pump(
        tester,
        DebugPage(
          strings: _debugStrings,
          build: _app,
          loadBackend: () async => const BuildInfo(version: '9.9', commitHash: 'abcdef1234567890'),
        ),
      );
      expect(find.text('Checking the backend…'), findsOneWidget);

      await tester.pumpAndSettle();

      expect(find.text('9.9'), findsOneWidget);
      expect(find.text('Same commit as the app'), findsOneWidget);
    });

    testWidgets('says so when the backend runs another commit', (tester) async {
      await _pump(
        tester,
        DebugPage(
          strings: _debugStrings,
          build: _app,
          loadBackend: () async => const BuildInfo(version: '9.9', commitHash: 'other'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Another commit than the app'), findsOneWidget);
    });

    testWidgets('says so when the backend cannot be reached', (tester) async {
      await _pump(
        tester,
        DebugPage(strings: _debugStrings, build: _app, loadBackend: () async => throw Exception('offline')),
      );
      await tester.pumpAndSettle();

      expect(find.text('Could not reach the backend.'), findsOneWidget);
    });

    testWidgets('says so when no backend is configured, and shows extra sections', (tester) async {
      await _pump(
        tester,
        const DebugPage(strings: _debugStrings, build: _app, extraSections: [Text('Telemetry tools')]),
      );
      await tester.pumpAndSettle();

      expect(find.text('No backend address.'), findsOneWidget);
      expect(find.text('Telemetry tools'), findsOneWidget);
    });
  });
}

void licensesAndHeaderTests() {
  testWidgets('showHeader: false hides the headline', (tester) async {
    await _pump(tester, AboutPage(strings: _aboutStrings, build: _app, showHeader: false));
    expect(find.text('About'), findsNothing);
    expect(find.text('Version'), findsOneWidget);
  });

  testWidgets('onOpenLicenses replaces the built-in license page', (tester) async {
    var opened = false;
    await _pump(tester, AboutPage(strings: _aboutStrings, build: _app, onOpenLicenses: () => opened = true));
    await tester.tap(find.byKey(const Key('about-licenses')));
    expect(opened, isTrue);
    expect(find.byType(LicensePage), findsNothing);
  });

  testWidgets('LicensesList lists packages without an app bar', (tester) async {
    LicenseRegistry.addLicense(() async* {
      yield const LicenseEntryWithLineBreaks(['test_package'], 'Test license text');
    });
    await _pump(tester, const LicensesList());
    await tester.pumpAndSettle();
    expect(find.text('test_package'), findsOneWidget);
    expect(find.byType(AppBar), findsNothing);
  });
}
