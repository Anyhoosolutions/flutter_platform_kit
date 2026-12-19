import 'package:anyhoo_collaboration_functions/src/document_store.dart';

/// A [DocumentStore] that keeps documents in a map. For tests, in this package and in apps.
class InMemoryDocumentStore implements DocumentStore {
  /// Document data by full path, such as `recipes/r1`.
  final Map<String, Map<String, dynamic>> documents = {};

  @override
  Future<T> getDocument<T>(
    String path,
    T Function(Map<String, dynamic>) fromJson,
  ) async {
    final data = documents[path];
    if (data == null) {
      throw Exception('Document not found: $path');
    }
    return fromJson(Map<String, dynamic>.from(data));
  }

  @override
  Future<Map<String, dynamic>?> getData(String path) async {
    final data = documents[path];
    return data == null ? null : Map<String, dynamic>.from(data);
  }

  @override
  Future<void> updateDocument(String path, Map<String, dynamic> data) async {
    final existing = documents[path];
    if (existing == null) {
      throw Exception('Document not found: $path');
    }
    documents[path] = {...existing, ...data};
  }

  @override
  Future<void> setDocument(String path, Map<String, dynamic> data) async {
    documents[path] = Map<String, dynamic>.from(data);
  }
}
