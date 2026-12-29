import 'dart:async';

import 'package:anyhoo_onboarding/anyhoo_onboarding.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> _pump(
  WidgetTester tester, {
  required List<OnboardingStep> steps,
  required FutureOr<Object?> Function(Map<String, Object?>) onFinish,
  Map<String, Object?> initialValues = const {},
  bool isSaving = false,
  bool hasError = false,
}) {
  return tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: OnboardingFlow(
          steps: steps,
          onFinish: onFinish,
          initialValues: initialValues,
          isSaving: isSaving,
          hasError: hasError,
        ),
      ),
    ),
  );
}

Finder get _next => find.byKey(const Key('onboarding_next'));
Finder get _back => find.byKey(const Key('onboarding_back'));
Finder get _skip => find.byKey(const Key('onboarding_skip'));

bool _enabled(WidgetTester tester, Finder button) => tester.widget<FilledButton>(button).onPressed != null;

void main() {
  final nameStep = OnboardingFormStep.text(key: 'name', title: 'Your name', label: 'Name');

  testWidgets('shows the steps in order', (tester) async {
    await _pump(
      tester,
      steps: const [
        OnboardingInfoStep(title: 'One', body: 'first body'),
        OnboardingInfoStep(title: 'Two'),
      ],
      onFinish: (_) => null,
    );

    expect(find.text('One'), findsOneWidget);
    expect(find.text('first body'), findsOneWidget);
    await tester.tap(_next);
    await tester.pump();
    expect(find.text('Two'), findsOneWidget);
    expect(find.text('One'), findsNothing);
  });

  testWidgets('the last step says Finish and finishes with the full map', (tester) async {
    Map<String, Object?>? result;
    await _pump(
      tester,
      steps: [
        const OnboardingInfoStep(title: 'Welcome'),
        nameStep,
        OnboardingFormStep.choice<String>(
          key: 'sport',
          title: 'Sport',
          options: const [
            OnboardingChoice(value: 'hurling', label: 'Hurling'),
            OnboardingChoice(value: 'camogie', label: 'Camogie'),
          ],
        ),
      ],
      onFinish: (values) => result = values,
    );

    await tester.tap(_next);
    await tester.pump();
    await tester.enterText(find.byType(TextField), 'Mia');
    await tester.pump();
    await tester.tap(_next);
    await tester.pump();
    expect(find.text('Next'), findsNothing);
    expect(find.text('Finish'), findsOneWidget);
    expect(_enabled(tester, _next), isFalse);
    await tester.tap(find.text('Camogie'));
    await tester.pump();
    await tester.tap(_next);
    await tester.pump();

    expect(result, {'name': 'Mia', 'sport': 'camogie'});
  });

  testWidgets('Back keeps what was entered', (tester) async {
    await _pump(
      tester,
      steps: [
        nameStep,
        const OnboardingInfoStep(title: 'Two'),
      ],
      onFinish: (_) => null,
    );

    await tester.enterText(find.byType(TextField), 'Mia');
    await tester.pump();
    await tester.tap(_next);
    await tester.pump();
    await tester.tap(_back);
    await tester.pump();

    expect(find.widgetWithText(TextField, 'Mia'), findsOneWidget);
    expect(_enabled(tester, _next), isTrue);
  });

  testWidgets('there is no Back on the first step', (tester) async {
    await _pump(tester, steps: [nameStep], onFinish: (_) => null);

    expect(tester.widget<Visibility>(find.ancestor(of: _back, matching: find.byType(Visibility))).visible, isFalse);
  });

  testWidgets('Next is disabled until the step is complete, and a blank value is not complete', (tester) async {
    await _pump(tester, steps: [nameStep], onFinish: (_) => null);

    expect(_enabled(tester, _next), isFalse);
    await tester.enterText(find.byType(TextField), '   ');
    await tester.pump();
    expect(_enabled(tester, _next), isFalse);
    expect(find.text('Required'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Mia');
    await tester.pump();
    expect(_enabled(tester, _next), isTrue);
    expect(find.text('Required'), findsNothing);
  });

  testWidgets('starts from the initial values', (tester) async {
    Map<String, Object?>? result;
    await _pump(tester, steps: [nameStep], initialValues: {'name': 'Mia'}, onFinish: (values) => result = values);

    expect(_enabled(tester, _next), isTrue);
    await tester.tap(_next);
    await tester.pump();
    expect(result, {'name': 'Mia'});
  });

  testWidgets('a skipped step is left out of the map', (tester) async {
    Map<String, Object?>? result;
    await _pump(
      tester,
      steps: [
        OnboardingFormStep.text(key: 'phone', title: 'Phone', skippable: true, required: false),
        OnboardingFormStep.text(key: 'name', title: 'Name'),
      ],
      initialValues: {'phone': '123'},
      onFinish: (values) => result = values,
    );

    await tester.tap(_skip);
    await tester.pump();
    expect(_skip.hitTestable(), findsNothing);
    await tester.enterText(find.byType(TextField), 'Mia');
    await tester.pump();
    await tester.tap(_next);
    await tester.pump();

    expect(result, {'name': 'Mia'});
  });

  testWidgets('the skip button only shows on skippable steps', (tester) async {
    await _pump(tester, steps: [nameStep], onFinish: (_) => null);

    expect(_skip.hitTestable(), findsNothing);
  });

  testWidgets('onFinish is called once while it is running', (tester) async {
    final completer = Completer<void>();
    var calls = 0;
    await _pump(
      tester,
      steps: const [OnboardingInfoStep(title: 'Only')],
      onFinish: (_) {
        calls++;
        return completer.future;
      },
    );

    await tester.tap(_next);
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(_enabled(tester, _next), isFalse);
    await tester.tap(_next, warnIfMissed: false);
    await tester.pump();
    completer.complete();
    await tester.pump();

    expect(calls, 1);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('false from onFinish shows an error, and Finish retries', (tester) async {
    var calls = 0;
    await _pump(
      tester,
      steps: const [OnboardingInfoStep(title: 'Only')],
      onFinish: (_) async => ++calls > 1,
    );

    await tester.tap(_next);
    await tester.pump();
    await tester.pump();
    expect(find.byKey(const Key('onboarding_error')), findsOneWidget);

    await tester.tap(_next);
    await tester.pump();
    await tester.pump();
    expect(calls, 2);
    expect(find.byKey(const Key('onboarding_error')), findsNothing);
  });

  testWidgets('a throwing onFinish shows an error', (tester) async {
    await _pump(
      tester,
      steps: const [OnboardingInfoStep(title: 'Only')],
      onFinish: (_) => throw StateError('nope'),
    );

    await tester.tap(_next);
    await tester.pump();
    await tester.pump();

    expect(find.byKey(const Key('onboarding_error')), findsOneWidget);
  });

  testWidgets('isSaving and hasError from the app are shown', (tester) async {
    await _pump(
      tester,
      steps: const [OnboardingInfoStep(title: 'Only')],
      onFinish: (_) => null,
      isSaving: true,
      hasError: true,
    );

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.byKey(const Key('onboarding_error')), findsOneWidget);
    expect(_enabled(tester, _next), isFalse);
  });

  testWidgets('labels can be replaced', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: OnboardingFlow(
            steps: const [OnboardingInfoStep(title: 'Only')],
            onFinish: (_) => null,
            labels: const OnboardingLabels(finish: 'Kom igång'),
          ),
        ),
      ),
    );

    expect(find.text('Kom igång'), findsOneWidget);
  });

  testWidgets('onSkip shows a button that leaves the whole flow', (tester) async {
    var skipped = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: OnboardingFlow(steps: [nameStep], onFinish: (_) => null, onSkip: () => skipped++),
        ),
      ),
    );

    await tester.tap(find.byKey(const Key('onboarding_skip_all')));

    expect(skipped, 1);
  });

  testWidgets('there is no skip-all button without onSkip', (tester) async {
    await _pump(tester, steps: [nameStep], onFinish: (_) => null);

    expect(find.byKey(const Key('onboarding_skip_all')), findsNothing);
  });

  testWidgets('centres the step content vertically between the top and the dots', (tester) async {
    await _pump(
      tester,
      steps: [OnboardingInfoStep(title: 'Welcome', body: 'Some words')],
      onFinish: (_) => true,
    );

    final title = tester.getCenter(find.text('Welcome')).dy;
    final dots = tester.getTopLeft(find.byKey(const Key('onboarding_dots'))).dy;
    // The content area runs from the top padding (24) to 16 above the dots.
    final middle = (24 + dots - 16) / 2;
    expect(title, closeTo(middle, 60));
    expect(title, greaterThan(150));
  });

  testWidgets('content taller than the screen still scrolls', (tester) async {
    tester.view.physicalSize = const Size(400, 300);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await _pump(
      tester,
      steps: [OnboardingInfoStep(title: 'Welcome', body: List.filled(60, 'Some words').join(' '))],
      onFinish: (_) => true,
    );

    expect(tester.takeException(), isNull);
    expect(find.byType(SingleChildScrollView), findsOneWidget);
  });
}
