import 'package:anyhoo_collaboration_flutter/src/repository/collaborative_document_repository.dart';
import 'package:anyhoo_collaboration_models/anyhoo_collaboration_models.dart';
import 'package:anyhoo_firebase/anyhoo_firebase.dart';

class FirestoreCollaborativeDocumentRepository implements CollaborativeDocumentRepository {
  FirestoreCollaborativeDocumentRepository({required this._firestoreService});

  final FirestoreService _firestoreService;

  @override
  Future<CollaborationSettings?> getCollaborationSettings(String collection, String documentId) async {
    final doc = await _firestoreService.getDocument(collaborationSettingsPath(collection, documentId));
    if (doc == null) return null;
    return CollaborationSettings.fromJson(doc);
  }

  @override
  Future<void> setCollaborative(String collection, String documentId, bool isCollaborative) async {
    final data = await _firestoreService.getDocument('$collection/$documentId');
    if (data == null) {
      throw Exception('Document not found');
    }

    // A document made before collaboration existed, or whose settings could not be written, has none. Updating a
    // document that is not there fails, so create the defaults.
    final settings = await getCollaborationSettings(collection, documentId);
    if (settings == null) {
      await _firestoreService.addDocument(
        path: collaborationSettingsCollection(collection, documentId),
        docId: 'info',
        data: CollaborationSettings(isCollaborative: isCollaborative, roles: {}, blockedUserIds: []).toJson(),
      );
      return;
    }

    await _firestoreService.updateDocument(collaborationSettingsCollection(collection, documentId), 'info', {
      'isCollaborative': isCollaborative,
    });
  }
}
