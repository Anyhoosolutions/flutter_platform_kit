import 'package:anyhoo_onboarding/anyhoo_onboarding.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _app({
  bool shouldShow = true,
  String? scope,
  bool paused = false,
  VoidCallback? onSkip,
  void Function(Map<String, Object?>)? onFinish,
}) {
  return MaterialApp(
    home: Scaffold(
      body: OnboardingGate(
        shouldShow: shouldShow,
        scope: scope,
        paused: paused,
        onSkip: onSkip,
        flowBuilder: (context, skip) => OnboardingFlow(
          steps: [OnboardingFormStep.text(key: 'name', title: 'Your name')],
          onSkip: skip,
          onFinish: (values) => onFinish?.call(values),
        ),
        child: const Text('the app'),
      ),
    ),
  );
}

Finder get _skip => find.byKey(const Key('onboarding_skip_all'));

void main() {
  testWidgets('shows the child when shouldShow is false', (tester) async {
    await tester.pumpWidget(_app(shouldShow: false));

    expect(find.text('the app'), findsOneWidget);
    expect(find.text('Your name'), findsNothing);
  });

  testWidgets('shows the child while paused, and acts when it resumes', (tester) async {
    await tester.pumpWidget(_app(paused: true));
    expect(find.text('the app'), findsOneWidget);
    expect(find.text('Your name'), findsNothing);

    await tester.pumpWidget(_app());
    expect(find.text('the app'), findsNothing);
    expect(find.text('Your name'), findsOneWidget);
  });

  testWidgets('shows the flow instead of the child when shouldShow is true', (tester) async {
    await tester.pumpWidget(_app());

    expect(find.text('Your name'), findsOneWidget);
    expect(find.text('the app'), findsNothing);
  });

  testWidgets('goes back to the child once shouldShow turns false', (tester) async {
    Map<String, Object?>? result;
    await tester.pumpWidget(_app(onFinish: (values) => result = values));
    await tester.enterText(find.byType(TextField), 'Mia');
    await tester.pump();
    await tester.tap(find.byKey(const Key('onboarding_next')));
    await tester.pump();
    expect(result, {'name': 'Mia'});

    await tester.pumpWidget(_app(shouldShow: false));
    expect(find.text('the app'), findsOneWidget);
  });

  testWidgets('there is no skip button without onSkip', (tester) async {
    await tester.pumpWidget(_app());

    expect(_skip, findsNothing);
  });

  testWidgets('skipping calls onSkip and hides the gate', (tester) async {
    var skipped = 0;
    await tester.pumpWidget(_app(scope: 'club-1', onSkip: () => skipped++));

    await tester.tap(_skip);
    await tester.pump();

    expect(skipped, 1);
    expect(find.text('the app'), findsOneWidget);
  });

  testWidgets('a skip only hides the gate for that scope', (tester) async {
    await tester.pumpWidget(_app(scope: 'club-1', onSkip: () {}));
    await tester.tap(_skip);
    await tester.pump();
    expect(find.text('the app'), findsOneWidget);

    await tester.pumpWidget(_app(scope: 'club-2', onSkip: () {}));
    expect(find.text('Your name'), findsOneWidget);

    await tester.pumpWidget(_app(scope: 'club-1', onSkip: () {}));
    expect(find.text('the app'), findsOneWidget);
  });

  testWidgets('a new scope starts the flow over', (tester) async {
    await tester.pumpWidget(_app(scope: 'club-1'));
    await tester.enterText(find.byType(TextField), 'Mia');
    await tester.pump();

    await tester.pumpWidget(_app(scope: 'club-2'));

    expect(find.widgetWithText(TextField, 'Mia'), findsNothing);
  });
}
