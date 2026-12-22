import 'package:anyhoo_collaboration_functions/anyhoo_collaboration_functions.dart';
import 'package:anyhoo_collaboration_models/anyhoo_collaboration_models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shelf/shelf.dart';

void main() {
  const owner = 'owner-1';
  const joiner = 'joiner-1';

  late InMemoryDocumentStore store;

  Map<String, dynamic> invite({
    String collection = 'recipes',
    String createdBy = owner,
    DateTime? expiresAt,
    String permission = 'editor',
  }) => InviteCode(
    code: 'c1',
    targetDocId: 'r1',
    targetCollection: collection,
    permission: CollaborationRole.values.byName(permission),
    previewData: const PreviewData(
      title: 'T',
      description: 'D',
      ownerDisplayName: 'O',
    ),
    createdById: createdBy,
    expiresAt: expiresAt ?? DateTime.now().add(const Duration(hours: 1)),
    isSingleUse: false,
    usedCount: 0,
    createdAt: DateTime.now(),
    updatedAt: DateTime.now(),
  ).toJson();

  InviteAcceptance acceptance({String userId = joiner}) => InviteAcceptance(
    id: 'a1',
    code: 'c1',
    userId: userId,
    status: InviteAcceptanceStatus.pending,
    createdAt: DateTime.now(),
    updatedAt: DateTime.now(),
  );

  void seed({
    bool collaborative = true,
    List<UserId> blocked = const [],
    Map<String, dynamic>? inviteData,
  }) {
    store.documents['recipes/r1'] = {
      'id': 'r1',
      'ownerId': owner,
      'title': 'T',
      'ownerName': 'Owner',
      'collection': 'recipes',
      'accessIds': [owner],
    };
    store.documents['recipes/r1/collaboration/info'] = CollaborationSettings(
      isCollaborative: collaborative,
      roles: const {},
      blockedUserIds: blocked,
    ).toJson();
    store.documents['inviteCodes/c1'] = inviteData ?? invite();
    store.documents['inviteAcceptances/a1'] = acceptance().toJson();
  }

  setUp(() => store = InMemoryDocumentStore());

  test(
    'accepting gives access, the role, and completes the acceptance',
    () async {
      seed();
      final response = await AcceptInviteService(
        store: store,
      ).handleAcceptInvite(acceptance());

      expect(response.statusCode, 200);
      expect(store.documents['recipes/r1']!['accessIds'], [owner, joiner]);
      expect(store.documents['recipes/r1/collaboration/info']!['roles'], {
        joiner: 'editor',
      });
      expect(store.documents['inviteCodes/c1']!['usedCount'], 1);
      expect(store.documents['inviteAcceptances/a1']!['status'], 'completed');
      expect(
        store.documents['inviteAcceptances/a1']!['collectionType'],
        'recipes',
      );
      expect(store.documents['inviteAcceptances/a1']!['itemId'], 'r1');
    },
  );

  test('works when the document does not store its id or collection', () async {
    seed();
    store.documents['recipes/r1']!
      ..remove('id')
      ..remove('collection');
    final response = await AcceptInviteService(
      store: store,
    ).handleAcceptInvite(acceptance());

    expect(response.statusCode, 200);
    expect(store.documents['recipes/r1']!['accessIds'], [owner, joiner]);
  });

  test('refuses when the document has no collaboration settings', () async {
    seed();
    store.documents.remove('recipes/r1/collaboration/info');
    final response = await AcceptInviteService(
      store: store,
    ).handleAcceptInvite(acceptance());
    expect(response.statusCode, 400);
    expect(await response.readAsString(), 'The document is not shared');
  });

  for (final c in [
    (
      'an expired invite',
      () => seed(
        inviteData: invite(
          expiresAt: DateTime.now().subtract(const Duration(minutes: 1)),
        ),
      ),
      'Invite code has expired',
    ),
    (
      'an invite from someone who is not the owner',
      () => seed(inviteData: invite(createdBy: 'someone-else')),
      'The owner of the document was not the one who created the invite code',
    ),
    (
      'a document that is not collaborative',
      () => seed(collaborative: false),
      'The document is not shared',
    ),
    (
      'a blocked user',
      () => seed(blocked: [joiner]),
      'User is blocked from accessing this document',
    ),
  ]) {
    test('refuses ${c.$1}', () async {
      c.$2();
      final response = await AcceptInviteService(
        store: store,
      ).handleAcceptInvite(acceptance());
      expect(response.statusCode, 400);
      expect(await response.readAsString(), c.$3);
      expect(store.documents['inviteAcceptances/a1']!['status'], 'pending');
      expect(store.documents['recipes/r1']!['accessIds'], [owner]);
    });
  }

  test('refuses a user who already has access', () async {
    seed();
    await AcceptInviteService(store: store).handleAcceptInvite(acceptance());
    final again = await AcceptInviteService(
      store: store,
    ).handleAcceptInvite(acceptance());
    expect(again.statusCode, 400);
    expect(
      await again.readAsString(),
      'User already has access to this document',
    );
  });

  test('refuses an invite that does not exist', () async {
    final response = await AcceptInviteService(
      store: store,
    ).handleAcceptInvite(acceptance());
    expect(response.statusCode, 400);
  });

  group('custom handlers', () {
    test(
      'handle invites to collections that are not collaborative documents',
      () async {
        seed(inviteData: invite(collection: 'clubs'));
        final joined = <UserId>[];
        final service = AcceptInviteService(
          store: store,
          customHandlers: {
            'clubs': (invite, userId) async {
              joined.add(userId);
              return null;
            },
          },
        );

        final response = await service.handleAcceptInvite(acceptance());

        expect(response.statusCode, 200);
        expect(joined, [joiner]);
        expect(store.documents['inviteCodes/c1']!['usedCount'], 1);
        expect(
          store.documents['inviteAcceptances/a1']!['collectionType'],
          'clubs',
        );
        expect(store.documents['recipes/r1']!['accessIds'], [
          owner,
        ], reason: 'no document is touched');
      },
    );

    test('can refuse', () async {
      seed(inviteData: invite(collection: 'clubs'));
      final service = AcceptInviteService(
        store: store,
        customHandlers: {
          'clubs': (invite, userId) async =>
              Response.badRequest(body: 'Not a club admin'),
        },
      );
      final response = await service.handleAcceptInvite(acceptance());
      expect(response.statusCode, 400);
      expect(store.documents['inviteAcceptances/a1']!['status'], 'pending');
    });
  });

  group('SyncCollaborationAccessService', () {
    test('writes the new accessIds to the parent document', () async {
      seed();
      store.documents['recipes/r1/collaboration/info'] =
          const CollaborationSettings(
            isCollaborative: true,
            roles: {joiner: CollaborationRole.viewer},
          ).toJson();
      await SyncCollaborationAccessService(store: store).sync(
        path: 'recipes/r1/collaboration/info',
        before: const CollaborationSettings(
          isCollaborative: true,
          roles: {},
        ).toJson(),
        after: store.documents['recipes/r1/collaboration/info'],
      );
      expect(store.documents['recipes/r1']!['accessIds'], [owner, joiner]);
    });
  });
}
