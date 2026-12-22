import 'package:anyhoo_auth/anyhoo_auth.dart';
import 'package:anyhoo_settings/anyhoo_settings.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/profile_test_support.dart';

void main() {
  test('initials come from the display name, then the email', () {
    expect(profileInitials('Ada Lovelace', 'ada@example.com'), 'AL');
    expect(profileInitials('', 'ada@example.com'), 'A');
    expect(profileInitials('  ', ''), '?');
  });

  test('a published name wins over the sign-in name', () async {
    final profiles = MemoryPublicProfileRepository()
      ..profiles['user-1'] = const PublicProfile(
        id: 'user-1',
        displayName: 'Public Ada',
        photoUrl: 'https://example.com/ada.png',
      );
    final accounts = FakeAuthCubit(
      const TestUser(
        id: 'user-1',
        email: 'ada@example.com',
        name: 'Google Ada',
        emailVerified: true,
        photoUrl: 'https://google.example/ada.png',
        providerIds: ['google.com'],
      ),
    );
    final cubit = _cubit(profiles, accounts);
    addTearDown(cubit.close);

    await cubit.load();

    expect(cubit.state.displayName, 'Public Ada');
    expect(cubit.state.photoUrl, 'https://example.com/ada.png');
    expect(cubit.state.isPrivateRelay, isFalse);
    expect(profiles.profiles.containsKey('user-1'), isTrue);
  });

  test('opening the profile does not publish a public profile', () async {
    final profiles = MemoryPublicProfileRepository();
    final accounts = FakeAuthCubit(
      const TestUser(
        id: 'user-1',
        email: 'ada@privaterelay.appleid.com',
        name: 'Ada',
        emailVerified: true,
        photoUrl: 'https://example.com/ada.png',
        providerIds: ['apple.com'],
      ),
    );
    final cubit = _cubit(profiles, accounts);
    addTearDown(cubit.close);

    await cubit.load();

    expect(profiles.profiles.containsKey('user-1'), isFalse);
    expect(cubit.state.displayName, 'Ada');
    expect(cubit.state.photoUrl, 'https://example.com/ada.png');
    expect(cubit.state.isPrivateRelay, isTrue);
    expect(cubit.state.email, 'ada@privaterelay.appleid.com');
  });

  test('saving a name before the first share updates sign-in only', () async {
    final profiles = MemoryPublicProfileRepository();
    final accounts = FakeAuthCubit(
      const TestUser(id: 'user-1', email: 'ada@example.com', providerIds: ['password']),
    );
    final cubit = _cubit(profiles, accounts);
    addTearDown(cubit.close);

    await cubit.load();
    await cubit.saveDisplayName('  Ada Lovelace  ');

    expect(cubit.state.displayName, 'Ada Lovelace');
    expect(cubit.state.notice, ProfileNotice.nameSaved);
    expect(profiles.profiles.containsKey('user-1'), isFalse);
    expect(accounts.user.name, 'Ada Lovelace');
    expect(accounts.updatedDisplayName, 'Ada Lovelace');
  });

  test('saving a name updates a profile that was already published', () async {
    final profiles = MemoryPublicProfileRepository()
      ..profiles['user-1'] = const PublicProfile(id: 'user-1', displayName: 'Ada', photoUrl: '');
    final accounts = FakeAuthCubit(
      const TestUser(id: 'user-1', email: 'ada@example.com', name: 'Ada', providerIds: ['password']),
    );
    final cubit = _cubit(profiles, accounts);
    addTearDown(cubit.close);

    await cubit.load();
    await cubit.saveDisplayName('Countess');

    expect(profiles.profiles['user-1']?.displayName, 'Countess');
    expect(profiles.profiles['user-1']?.toJson().containsKey('email'), isFalse);
  });

  test('a failed delete restores the public profile', () async {
    final profiles = MemoryPublicProfileRepository()
      ..profiles['user-1'] = const PublicProfile(id: 'user-1', displayName: 'Ada', photoUrl: '');
    final accounts = FakeAuthCubit(
      const TestUser(
        id: 'user-1',
        email: 'ada@example.com',
        name: 'Ada',
        emailVerified: true,
        providerIds: ['password'],
      ),
      deleteError: const AnyhooAuthException('requires-recent-login'),
    );
    final cubit = _cubit(profiles, accounts);
    addTearDown(cubit.close);

    await cubit.load();
    await cubit.deleteAccount(currentPassword: 'secret');

    expect(cubit.state.error, ProfileError.recentLoginRequired);
    expect(profiles.profiles['user-1']?.displayName, 'Ada');
  });

  test('auth error codes map to profile errors', () async {
    for (final (code, expected) in [
      ('wrong-password', ProfileError.wrongPassword),
      ('weak-password', ProfileError.weakPassword),
      ('no-user', ProfileError.noUser),
      ('something-else', ProfileError.generic),
    ]) {
      final accounts = FakeAuthCubit(
        const TestUser(id: 'user-1', email: 'ada@example.com', providerIds: ['password']),
        deleteError: AnyhooAuthException(code),
      );
      final cubit = _cubit(MemoryPublicProfileRepository(), accounts);
      addTearDown(cubit.close);

      await cubit.load();
      await cubit.deleteAccount(currentPassword: 'secret');

      expect(cubit.state.error, expected, reason: code);
    }
  });
}

ProfileCubit<TestUser> _cubit(MemoryPublicProfileRepository profiles, FakeAuthCubit accounts) {
  final publicProfiles = PublicProfileCubit(repository: profiles, userId: accounts.user.id);
  addTearDown(publicProfiles.close);
  return ProfileCubit<TestUser>(publicProfiles: publicProfiles, authCubit: accounts, adapter: testAdapter);
}
