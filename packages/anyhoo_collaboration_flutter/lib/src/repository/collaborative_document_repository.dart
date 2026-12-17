import 'package:anyhoo_collaboration_models/anyhoo_collaboration_models.dart';

abstract class CollaborativeDocumentRepository {
  Future<CollaborationSettings?> getCollaborationSettings(
    String collection,
    String documentId,
  );

  Future<void> setCollaborative(
    String collection,
    String documentId,
    bool isCollaborative,
  );
}
