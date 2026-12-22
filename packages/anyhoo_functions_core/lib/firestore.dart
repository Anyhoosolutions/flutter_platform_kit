/// The Firestore adapter for `DocumentStore`. Kept out of `anyhoo_functions_core.dart` so code
/// that only needs the services and the in-memory store (such as tests) does not import
/// `google_cloud_firestore`.
library;

export 'src/firestore_document_store.dart';
