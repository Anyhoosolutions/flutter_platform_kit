import 'package:anyhoo_auth/anyhoo_auth.dart';
import 'package:anyhoo_collaboration_flutter/anyhoo_collaboration_flutter.dart';
import 'package:flutter_test/flutter_test.dart';

class _FailingProfiles implements PublicProfileRepository {
  @override
  Future<PublicProfile?> get(String userId) async => null;

  @override
  Stream<PublicProfile?> watch(String userId) => const Stream.empty();

  @override
  Future<void> save(PublicProfile profile) => Future.error(Exception('denied'));
}

/// Never completes the acceptance, as when the Cloud Function is down.
class _NeverCompletes extends InMemoryInviteCodeRepository {
  @override
  Future<InviteAcceptance?> getInviteAccept(
    InviteCode inviteCode,
    UserId userId,
  ) async => null;
}

InviteCode _invite() => InviteCode(
  code: 'abc123',
  targetDocId: 'r1',
  targetCollection: 'recipes',
  permission: CollaborationRole.viewer,
  previewData: const PreviewData(
    title: 'T',
    description: 'D',
    ownerDisplayName: 'O',
  ),
  createdById: 'owner',
  expiresAt: DateTime.now().add(const Duration(hours: 1)),
  isSingleUse: false,
  usedCount: 0,
  createdAt: DateTime.now(),
  updatedAt: DateTime.now(),
);

void main() {
  test('getCode loads the invite', () async {
    final invite = _invite();
    final cubit = AcceptInviteCodeCubit(
      inviteCodeRepository: InMemoryInviteCodeRepository(
        inviteCodes: {'abc123': invite},
      ),
      currentUserId: 'joiner',
    );
    await cubit.getCode('abc123');
    expect(cubit.state.data, isA<AcceptInviteCodeLoadedInviteCodeStateData>());
    expect(cubit.state.errorMessage, isNull);
  });

  test('getCode says so when the invite does not exist', () async {
    final cubit = AcceptInviteCodeCubit(
      inviteCodeRepository: InMemoryInviteCodeRepository(),
      currentUserId: 'joiner',
    );
    await cubit.getCode('nope');
    expect(cubit.state.errorMessage, contains('Error getting invite code'));
  });

  test('acceptInvite ends accepted, with where to go', () async {
    final cubit = AcceptInviteCodeCubit(
      inviteCodeRepository: InMemoryInviteCodeRepository(),
      currentUserId: 'joiner',
    );
    await cubit.acceptInvite(_invite());
    final data = cubit.state.data! as AcceptInviteCodeInviteAcceptedStateData;
    expect(data.inviteAcceptance.collectionType, 'recipes');
    expect(data.inviteAcceptance.itemId, 'r1');
  });

  test(
    'publishes the joiner profile, and joining works even if that fails',
    () async {
      final cubit = AcceptInviteCodeCubit(
        inviteCodeRepository: InMemoryInviteCodeRepository(),
        currentUserId: 'joiner',
        publicProfiles: _FailingProfiles(),
        currentProfile: const PublicProfile(
          id: 'joiner',
          displayName: 'J',
          photoUrl: '',
        ),
      );
      await cubit.acceptInvite(_invite());
      expect(cubit.state.data, isA<AcceptInviteCodeInviteAcceptedStateData>());
    },
  );

  test(
    'times out with an error when the function never completes it',
    () async {
      final cubit = AcceptInviteCodeCubit(
        inviteCodeRepository: _NeverCompletes(),
        currentUserId: 'joiner',
        acceptTimeout: const Duration(milliseconds: 300),
      );
      await cubit.acceptInvite(_invite());
      expect(cubit.state.errorMessage, contains("couldn't read updated data"));
    },
  );
}
