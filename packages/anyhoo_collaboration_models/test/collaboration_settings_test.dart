import 'package:anyhoo_collaboration_models/anyhoo_collaboration_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('CollaborationSettings', () {
    test('round-trips through json', () {
      const settings = CollaborationSettings(
        isCollaborative: true,
        roles: {'u1': CollaborationRole.editor, 'u2': CollaborationRole.viewer},
        blockedUserIds: ['u3'],
        grantedBy: {
          'e1': ['u4'],
        },
      );
      expect(CollaborationSettings.fromJson(settings.toJson()), settings);
    });

    test('optional fields default to empty', () {
      final settings = CollaborationSettings.fromJson({
        'isCollaborative': false,
        'roles': <String, dynamic>{},
      });
      expect(settings.blockedUserIds, isEmpty);
      expect(settings.grantedBy, isEmpty);
    });

    test('reads the older ClubStack field name isShared', () {
      final settings = CollaborationSettings.fromJson({
        'isShared': true,
        'roles': {'u1': 'viewer'},
      });
      expect(settings.isCollaborative, isTrue);
      expect(settings.roles['u1'], CollaborationRole.viewer);
    });

    test('reads the earlier name grantedByEvents and writes grantedBy', () {
      final settings = CollaborationSettings.fromJson({
        'isCollaborative': false,
        'roles': <String, dynamic>{},
        'grantedByEvents': {
          'e1': ['u1'],
        },
      });
      expect(settings.grantedBy, {
        'e1': ['u1'],
      });
      final json = settings.toJson();
      expect(json['grantedBy'], isNotEmpty);
      expect(json.containsKey('grantedByEvents'), isFalse);
    });

    test('always writes isCollaborative', () {
      final json = const CollaborationSettings(
        isCollaborative: true,
        roles: {},
      ).toJson();
      expect(json['isCollaborative'], isTrue);
      expect(json.containsKey('isShared'), isFalse);
    });

    test('paths', () {
      expect(
        collaborationSettingsPath('recipes', 'r1'),
        'recipes/r1/collaboration/info',
      );
      expect(
        collaborationSettingsCollection('recipes', 'r1'),
        'recipes/r1/collaboration',
      );
    });
  });

  group('CollaborativeDocumentImpl', () {
    test('description may be missing', () {
      final doc = CollaborativeDocumentImpl.fromJson({
        'id': 'd1',
        'ownerId': 'u1',
        'title': 'T',
        'ownerName': 'Owner',
        'collection': 'recipes',
        'accessIds': ['u1'],
      });
      expect(doc.description, isNull);
      expect(doc.accessIds, ['u1']);
    });
  });

  group('InviteCode', () {
    test('round-trips through json', () {
      final code = InviteCode(
        code: 'abc123',
        targetDocId: 'd1',
        targetCollection: 'recipes',
        permission: CollaborationRole.editor,
        previewData: const PreviewData(
          title: 'T',
          description: 'D',
          ownerDisplayName: 'O',
        ),
        createdById: 'u1',
        expiresAt: DateTime.utc(2030),
        isSingleUse: false,
        usedCount: 0,
        createdAt: DateTime.utc(2026),
        updatedAt: DateTime.utc(2026),
      );
      expect(InviteCode.fromJson(code.toJson()), code);
    });
  });
}
