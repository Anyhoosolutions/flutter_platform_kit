/// The only Firestore surface the collaboration functions need.
///
/// Each project's `FirestoreService` already has methods like these, so the
/// adapter in the project is a few lines (see `docs/anyhoo_collaboration/README.md`).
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
