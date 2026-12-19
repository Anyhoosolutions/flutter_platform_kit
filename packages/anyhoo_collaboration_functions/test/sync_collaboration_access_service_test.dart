import 'package:anyhoo_collaboration_functions/anyhoo_collaboration_functions.dart';
import 'package:anyhoo_collaboration_models/anyhoo_collaboration_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const owner = 'owner-1';
  const viewer = 'viewer-1';
  const editor = 'editor-1';

  CollaborationSettings info({
    required bool isCollaborative,
    List<UserId> blockedUserIds = const [],
    Map<UserId, CollaborationRole> roles = const {},
    List<UserId> accessIds = const [],
  }) {
    return CollaborationSettings(
      isCollaborative: isCollaborative,
      roles: roles,
      blockedUserIds: blockedUserIds,
    );
  }

  test('turning collaboration off keeps only the owner', () {
    final next = nextAccessIds(
      ownerId: owner,
      accessIds: [owner, viewer, editor],
      before: info(
        isCollaborative: true,
        roles: {viewer: CollaborationRole.viewer},
      ),
      after: info(
        isCollaborative: false,
        roles: {viewer: CollaborationRole.viewer},
      ),
    );

    expect(next, [owner]);
  });

  test(
    'turning collaboration on restores role members except blocked users',
    () {
      final next = nextAccessIds(
        ownerId: owner,
        accessIds: [owner],
        before: info(
          isCollaborative: false,
          roles: {
            viewer: CollaborationRole.viewer,
            editor: CollaborationRole.editor,
          },
        ),
        after: info(
          isCollaborative: true,
          roles: {
            viewer: CollaborationRole.viewer,
            editor: CollaborationRole.editor,
          },
          blockedUserIds: [editor],
        ),
      );

      expect(next, [owner, viewer]);
    },
  );

  test(
    'blocking a user removes them and unblocking does not add them back',
    () {
      final blocked = nextAccessIds(
        ownerId: owner,
        accessIds: [owner, viewer, editor],
        before: info(isCollaborative: true),
        after: info(isCollaborative: true, blockedUserIds: [viewer]),
      );
      expect(blocked, [owner, editor]);

      final unblocked = nextAccessIds(
        ownerId: owner,
        accessIds: [owner, editor],
        before: info(isCollaborative: true, blockedUserIds: [viewer]),
        after: info(isCollaborative: true, blockedUserIds: []),
      );
      expect(unblocked, isNull);
    },
  );

  test(
    'adding a role while already set as collaborative copies that user into accessIds',
    () {
      final next = nextAccessIds(
        ownerId: owner,
        accessIds: [owner],
        before: info(
          isCollaborative: true,
          roles: {viewer: CollaborationRole.viewer},
        ),
        after: info(
          isCollaborative: true,
          roles: {
            viewer: CollaborationRole.viewer,
            editor: CollaborationRole.editor,
          },
        ),
      );

      expect(next, [owner, viewer, editor]);
    },
  );

  test(
    'leaves accessIds alone when setting to collaborative inputs did not change',
    () {
      final next = nextAccessIds(
        ownerId: owner,
        accessIds: [owner, viewer],
        before: info(
          isCollaborative: true,
          roles: {viewer: CollaborationRole.viewer},
        ),
        after: info(
          isCollaborative: true,
          roles: {viewer: CollaborationRole.viewer},
        ),
      );

      expect(next, isNull);
    },
  );

  test('collaborative settings path points at the parent document', () {
    expect(
      parentPathForCollaborationSettings('groups/group-1/collaboration/info'),
      'groups/group-1',
    );
  });

  group('grantedBy', () {
    CollaborationSettings withGrants({
      required bool isCollaborative,
      Map<String, List<UserId>> grants = const {},
      Map<UserId, CollaborationRole> roles = const {},
      List<UserId> blocked = const [],
    }) => CollaborationSettings(
      isCollaborative: isCollaborative,
      roles: roles,
      blockedUserIds: blocked,
      grantedBy: grants,
    );

    test(
      'people granted through another document can read even when the document is not collaborative',
      () {
        final next = nextAccessIds(
          ownerId: owner,
          accessIds: [owner],
          before: withGrants(isCollaborative: false),
          after: withGrants(
            isCollaborative: false,
            grants: {
              'e1': [viewer],
            },
          ),
        );
        expect(next, [owner, viewer]);
      },
    );

    test('removing the grant removes access', () {
      final next = nextAccessIds(
        ownerId: owner,
        accessIds: [owner, viewer],
        before: withGrants(
          isCollaborative: false,
          grants: {
            'e1': [viewer],
          },
        ),
        after: withGrants(isCollaborative: false),
      );
      expect(next, [owner]);
    });

    test('a user with both a role and a grant appears once', () {
      final next = nextAccessIds(
        ownerId: owner,
        accessIds: [owner],
        before: withGrants(isCollaborative: true),
        after: withGrants(
          isCollaborative: true,
          roles: {viewer: CollaborationRole.viewer},
          grants: {
            'e1': [viewer],
          },
        ),
      );
      expect(next, [owner, viewer]);
    });

    test('blocked users get no access through a grant either', () {
      final next = nextAccessIds(
        ownerId: owner,
        accessIds: [owner],
        before: withGrants(isCollaborative: false),
        after: withGrants(
          isCollaborative: false,
          grants: {
            'e1': [viewer],
          },
          blocked: [viewer],
        ),
      );
      expect(next, isNull);
    });
  });
}
