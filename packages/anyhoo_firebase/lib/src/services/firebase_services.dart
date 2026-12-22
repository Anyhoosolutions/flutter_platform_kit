import 'package:anyhoo_firebase/src/config/firebase_initializer.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';

/// The Firebase instances the app talks to.
///
/// They come from the [FirebaseInitializer], which can use a second Firebase app (for the emulator project id on
/// Android, where the native default app has the real one). The `.instance` getters would read the default app
/// instead, so use these. Call [use] with the initializer from `initializeFirebase`. Before [use] runs, as in unit
/// tests, they fall back to `.instance`.
abstract final class FirebaseServices {
  static FirebaseInitializer? _initializer;

  static void use(FirebaseInitializer initializer) => _initializer = initializer;

  static FirebaseAuth get auth => _initializer?.getAuth() ?? FirebaseAuth.instance;

  static FirebaseFirestore get firestore => _initializer?.getFirestore() ?? FirebaseFirestore.instance;

  static FirebaseStorage get storage => _initializer?.getStorage() ?? FirebaseStorage.instance;
}
