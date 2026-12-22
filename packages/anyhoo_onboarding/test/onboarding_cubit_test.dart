import 'dart:async';

import 'package:anyhoo_auth/anyhoo_auth.dart';
import 'package:anyhoo_models/anyhoo_models.dart';
import 'package:anyhoo_onboarding/anyhoo_onboarding.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _User implements AnyhooUser {
  const _User({required this.id, this.name = '', this.onboardingCompleted = false});

  @override
  final String id;
  final String name;
  final bool onboardingCompleted;

  @override
  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'onboardingCompleted': onboardingCompleted};
}

class _MockAuthCubit extends MockCubit<AnyhooAuthState<_User>> implements AnyhooAuthCubit<_User> {}

Future<_User> _apply(_User user, Map<String, Object?> values) async =>
    _User(id: user.id, name: values['name'] as String, onboardingCompleted: true);

void main() {
  late _MockAuthCubit auth;
  late List<_User> saved;

  setUpAll(() => registerFallbackValue(const _User(id: 'fallback')));

  setUp(() {
    saved = [];
    auth = _MockAuthCubit();
    when(() => auth.state).thenReturn(
      AnyhooAuthState<_User>(
        user: const _User(id: 'me', name: 'Old'),
      ),
    );
    when(() => auth.saveUser(any())).thenAnswer((invocation) async {
      saved.add(invocation.positionalArguments.first as _User);
    });
  });

  blocTest<OnboardingCubit<_User>, OnboardingState>(
    'applies the values and saves the user',
    build: () => OnboardingCubit<_User>(authCubit: auth, applyValues: _apply),
    act: (cubit) async => expect(await cubit.complete({'name': 'Mia'}), isTrue),
    expect: () => const [OnboardingState(isSaving: true), OnboardingState()],
    verify: (_) {
      expect(saved.single.name, 'Mia');
      expect(saved.single.onboardingCompleted, isTrue);
    },
  );

  blocTest<OnboardingCubit<_User>, OnboardingState>(
    'sets hasError when saving throws, and can be retried',
    build: () => OnboardingCubit<_User>(authCubit: auth, applyValues: _apply),
    setUp: () => when(() => auth.saveUser(any())).thenThrow(StateError('nope')),
    act: (cubit) async => expect(await cubit.complete({'name': 'Mia'}), isFalse),
    expect: () => const [OnboardingState(isSaving: true), OnboardingState(hasError: true)],
  );

  blocTest<OnboardingCubit<_User>, OnboardingState>(
    'sets hasError when applying the values throws',
    build: () => OnboardingCubit<_User>(authCubit: auth, applyValues: (_, _) => throw StateError('nope')),
    act: (cubit) => cubit.complete({}),
    expect: () => const [OnboardingState(isSaving: true), OnboardingState(hasError: true)],
    verify: (_) => verifyNever(() => auth.saveUser(any())),
  );

  blocTest<OnboardingCubit<_User>, OnboardingState>(
    'clears the error when trying again',
    build: () => OnboardingCubit<_User>(authCubit: auth, applyValues: _apply),
    seed: () => const OnboardingState(hasError: true),
    act: (cubit) => cubit.complete({'name': 'Mia'}),
    expect: () => const [OnboardingState(isSaving: true), OnboardingState()],
  );

  blocTest<OnboardingCubit<_User>, OnboardingState>(
    'does nothing while already saving',
    build: () => OnboardingCubit<_User>(authCubit: auth, applyValues: _apply),
    seed: () => const OnboardingState(isSaving: true),
    act: (cubit) async => expect(await cubit.complete({'name': 'Mia'}), isFalse),
    expect: () => const <OnboardingState>[],
    verify: (_) => verifyNever(() => auth.saveUser(any())),
  );

  blocTest<OnboardingCubit<_User>, OnboardingState>(
    'does nothing when nobody is signed in',
    build: () => OnboardingCubit<_User>(authCubit: auth, applyValues: _apply),
    setUp: () => when(() => auth.state).thenReturn(AnyhooAuthState<_User>(user: null)),
    act: (cubit) => cubit.complete({'name': 'Mia'}),
    expect: () => const <OnboardingState>[],
    verify: (_) => verifyNever(() => auth.saveUser(any())),
  );

  test('a second call during a save is ignored', () async {
    final gate = Completer<void>();
    when(() => auth.saveUser(any())).thenAnswer((_) => gate.future);
    final cubit = OnboardingCubit<_User>(authCubit: auth, applyValues: _apply);

    final first = cubit.complete({'name': 'Mia'});
    final second = await cubit.complete({'name': 'Mia'});
    gate.complete();

    expect(second, isFalse);
    expect(await first, isTrue);
    verify(() => auth.saveUser(any())).called(1);
  });
}
