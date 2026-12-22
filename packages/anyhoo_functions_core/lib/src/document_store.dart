/// The Firestore surface Cloud Functions need, as a seam for tests.
///
/// Paths are Firestore document paths (`recipes/r1/collaboration/info`), and the
/// code relies on that nesting, so this is not a way to swap databases. It is the
/// seam that lets services run against [InMemoryDocumentStore] in tests.
/// In a Cloud Function use `FirestoreDocumentStore` from
/// `package:anyhoo_functions_core/firestore.dart`.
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

  /// Creates a document. Throws when it already exists.
  Future<void> createDocument(String path, Map<String, dynamic> data);

  /// Creates or overwrites a document.
  Future<void> setDocument(String path, Map<String, dynamic> data);
}
