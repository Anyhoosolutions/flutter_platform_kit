import 'package:anyhoo_functions_core/anyhoo_functions_core.dart';
import 'package:anyhoo_notifications_models/anyhoo_notifications_models.dart';

/// A device registration together with the user it belongs to.
class UserDevice {
  const UserDevice(this.uid, this.registration);

  final String uid;
  final DeviceRegistration registration;
}

/// The queries the sender needs that `DocumentStore` does not offer: listing a collection, a
/// query across all users, and deleting. Use `FirestoreDeviceRegistrationStore` from
/// `package:anyhoo_notifications_functions/firestore.dart` in a function.
abstract interface class DeviceRegistrationStore {
  /// All registrations of [uid].
  Future<List<DeviceRegistration>> listDevices(String uid);

  /// Registrations of any user whose `lastSeenAt` is before [cutoff].
  Future<List<UserDevice>> listDevicesSeenBefore(DateTime cutoff);

  Future<void> deleteDevice(String uid, String installId);
}

/// Reads and deletes in an [InMemoryDocumentStore], for tests.
class InMemoryDeviceRegistrationStore implements DeviceRegistrationStore {
  InMemoryDeviceRegistrationStore(this._documents);

  final InMemoryDocumentStore _documents;

  static final _devicePath = RegExp(r'^users/([^/]+)/devices/[^/]+$');

  @override
  Future<List<DeviceRegistration>> listDevices(String uid) async => [
    for (final entry in _documents.documents.entries)
      if (_devicePath.firstMatch(entry.key)?.group(1) == uid)
        DeviceRegistration.fromJson(entry.value),
  ];

  @override
  Future<List<UserDevice>> listDevicesSeenBefore(DateTime cutoff) async => [
    for (final entry in _documents.documents.entries)
      if (_devicePath.firstMatch(entry.key) case final match?)
        if (DeviceRegistration.fromJson(entry.value) case final device
            when device.lastSeenAt.isBefore(cutoff))
          UserDevice(match.group(1)!, device),
  ];

  @override
  Future<void> deleteDevice(String uid, String installId) async {
    _documents.documents.remove(devicePath(uid, installId));
  }
}
