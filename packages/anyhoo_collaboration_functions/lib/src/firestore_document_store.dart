import 'package:anyhoo_collaboration_functions/src/document_store.dart';
import 'package:google_cloud_firestore/google_cloud_firestore.dart';

/// A [DocumentStore] over Firestore, for Cloud Functions written in Dart.
///
/// ```dart
/// final store = FirestoreDocumentStore(firebase.adminApp.firestore());
/// ```
class FirestoreDocumentStore implements DocumentStore {
  FirestoreDocumentStore(this._firestore);

  final Firestore _firestore;

  @override
  Future<Map<String, dynamic>?> getData(String path) async {
    final snapshot = await _firestore.doc(path).get();
    return snapshot.exists ? snapshot.data() : null;
  }

  @override
  Future<T> getDocument<T>(
    String path,
    T Function(Map<String, dynamic>) fromJson,
  ) async {
    final data = await getData(path);
    if (data == null) throw Exception('Document not found: $path');
    return fromJson(data);
  }

  @override
  Future<void> updateDocument(String path, Map<String, dynamic> data) =>
      _firestore.doc(path).update(data);

  @override
  Future<void> setDocument(String path, Map<String, dynamic> data) =>
      _firestore.doc(path).set(data);
}
