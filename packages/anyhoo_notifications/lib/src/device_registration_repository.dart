import 'package:anyhoo_firebase/anyhoo_firebase.dart';
import 'package:anyhoo_notifications_models/anyhoo_notifications_models.dart';

/// Reads and writes this user's device registrations.
abstract class DeviceRegistrationRepository {
  Future<DeviceRegistration?> get(String uid, String installId);

  /// Creates or replaces the registration, keyed by its install id.
  Future<void> save(String uid, DeviceRegistration registration);

  Future<void> delete(String uid, String installId);
}

/// Stores registrations at `users/{uid}/devices/{installId}`.
class FirestoreDeviceRegistrationRepository
    implements DeviceRegistrationRepository {
  FirestoreDeviceRegistrationRepository({required this._firestoreService});

  final FirestoreService _firestoreService;

  @override
  Future<DeviceRegistration?> get(String uid, String installId) async {
    final json = await _firestoreService.getDocument(
      devicePath(uid, installId),
    );
    return json == null ? null : DeviceRegistration.fromJson(json);
  }

  @override
  Future<void> save(String uid, DeviceRegistration registration) async {
    await _firestoreService.addDocument(
      path: devicesCollectionPath(uid),
      docId: registration.installId,
      data: registration.toJson(),
    );
  }

  @override
  Future<void> delete(String uid, String installId) =>
      _firestoreService.deleteDocument(devicesCollectionPath(uid), installId);
}

/// Keeps registrations in memory, for fake-data mode and tests.
class InMemoryDeviceRegistrationRepository
    implements DeviceRegistrationRepository {
  final Map<String, DeviceRegistration> _byPath = {};

  /// All stored registrations by document path, for assertions.
  Map<String, DeviceRegistration> get all => Map.unmodifiable(_byPath);

  @override
  Future<DeviceRegistration?> get(String uid, String installId) async =>
      _byPath[devicePath(uid, installId)];

  @override
  Future<void> save(String uid, DeviceRegistration registration) async {
    _byPath[devicePath(uid, registration.installId)] = registration;
  }

  @override
  Future<void> delete(String uid, String installId) async {
    _byPath.remove(devicePath(uid, installId));
  }
}
