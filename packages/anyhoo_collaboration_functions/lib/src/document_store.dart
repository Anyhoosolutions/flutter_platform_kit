/// The only Firestore surface the collaboration functions need.
///
/// Paths are Firestore document paths (`recipes/r1/collaboration/info`), and the
/// services rely on that nesting, so this is not a way to swap databases. It is the
/// seam that lets the services run against [InMemoryDocumentStore] in tests.
/// In a Cloud Function use `FirestoreDocumentStore` from
/// `package:anyhoo_collaboration_functions/firestore.dart`.
abstract interface class DocumentStore {
  /// Reads and converts a document. Throws when it does not exist.
  Future<T> getDocument<T>(
    String path,
    T Function(Map<String, dynamic>) fromJson,
  );

  /// Raw data of a document, or null when it does not exist.
  Future<Map<String, dynamic>?> getData(String path);

  /// Updates fields of an existing document.
  Future<void> updateDocument(String path, Map<String, dynamic> data);

  /// Creates or overwrites a document.
  Future<void> setDocument(String path, Map<String, dynamic> data);
}
