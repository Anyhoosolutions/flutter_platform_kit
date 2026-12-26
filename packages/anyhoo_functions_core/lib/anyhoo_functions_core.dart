/// Building blocks for Cloud Functions written in Dart. Pure Dart, no Flutter.
///
/// `FirestoreDocumentStore` lives in `package:anyhoo_functions_core/firestore.dart`, so code
/// that only needs the interface and the in-memory store does not import the Admin SDK.
library;

export 'src/app_check_auth.dart';
export 'src/app_version_handler.dart';
export 'src/document_store.dart';
export 'src/handler_helpers.dart';
export 'src/in_memory_document_store.dart';
export 'src/internal_auth.dart';
