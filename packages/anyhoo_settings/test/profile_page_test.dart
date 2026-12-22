import 'package:anyhoo_auth/anyhoo_auth.dart';
import 'package:anyhoo_design_system/anyhoo_design_system.dart';
import 'package:anyhoo_settings/anyhoo_settings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/profile_test_support.dart';

void main() {
  testWidgets('shows the email, verification, and sign-in methods', (tester) async {
    final accounts = FakeAuthCubit(
      const TestUser(
        id: 'user-1',
        email: 'ada@privaterelay.appleid.com',
        name: 'Ada Lovelace',
        emailVerified: true,
        providerIds: ['apple.com', 'google.com'],
      ),
    );

    await _pumpProfile(tester, accounts);

    expect(find.text('Ada Lovelace'), findsOneWidget);
    expect(find.textContaining('ada@privaterelay.appleid.com'), findsOneWidget);
    expect(find.textContaining('Verified'), findsOneWidget);
    expect(find.textContaining('Apple private relay'), findsOneWidget);
    expect(find.text('Apple and Google'), findsOneWidget);
    expect(find.text('Change password'), findsNothing);
  });

  testWidgets('shows the app extra sections under the card', (tester) async {
    final accounts = FakeAuthCubit(const TestUser(id: 'user-1', email: 'ada@example.com', name: 'Ada'));

    await _pumpProfile(tester, accounts, extraSections: const [Text('Collaboration note')]);

    expect(find.text('Collaboration note'), findsOneWidget);
  });

  testWidgets('edits the display name other people see', (tester) async {
    final accounts = FakeAuthCubit(
      const TestUser(id: 'user-1', email: 'ada@example.com', name: 'Ada', providerIds: ['password']),
    );

    await _pumpProfile(tester, accounts);

    expect(find.text('Not verified'), findsOneWidget);
    expect(find.text('Email and password'), findsOneWidget);

    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('profile-name-field')), 'Countess');
    await tester.tap(find.byKey(const Key('profile-name-save')));
    await tester.pumpAndSettle();

    expect(find.text('Countess'), findsOneWidget);
    await tester.scrollUntilVisible(find.byKey(const Key('profile-notice')), 200);
    expect(find.text('Display name saved.'), findsOneWidget);
    expect(accounts.user.name, 'Countess');
  });

  testWidgets('a guest account has no email and no password actions', (tester) async {
    await _pumpProfile(tester, FakeAuthCubit(const TestUser(id: 'guest', isAnonymous: true)));

    expect(find.text('Name not set'), findsOneWidget);
    expect(find.text('Signed in as a guest'), findsWidgets);
    expect(find.text('Change password'), findsNothing);
    expect(find.text('Send verification email'), findsNothing);
  });
}

Future<void> _pumpProfile(
  WidgetTester tester,
  FakeAuthCubit accounts, {
  List<Widget> extraSections = const [],
}) async {
  final publicProfiles = PublicProfileCubit(repository: MemoryPublicProfileRepository(), userId: accounts.user.id);
  final cubit = ProfileCubit<TestUser>(publicProfiles: publicProfiles, authCubit: accounts, adapter: testAdapter);
  addTearDown(cubit.close);
  addTearDown(publicProfiles.close);
  await cubit.load();

  await tester.pumpWidget(
    MaterialApp(
      theme: AnyhooTheme.light(),
      home: Scaffold(
        body: BlocProvider<AnyhooAuthCubit<TestUser>>.value(
          value: accounts,
          child: BlocProvider<ProfileCubit<TestUser>>.value(
            value: cubit,
            child: ProfilePage<TestUser>(strings: testStrings, extraSections: extraSections),
          ),
        ),
      ),
    ),
  );
}
