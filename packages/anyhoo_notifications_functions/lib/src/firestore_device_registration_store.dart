import 'package:anyhoo_notifications_functions/src/device_registration_store.dart';
import 'package:anyhoo_notifications_models/anyhoo_notifications_models.dart';
import 'package:google_cloud_firestore/google_cloud_firestore.dart';

/// A [DeviceRegistrationStore] over Firestore, for Cloud Functions written in Dart.
///
/// ```dart
/// final devices = FirestoreDeviceRegistrationStore(firebase.adminApp.firestore());
/// ```
///
/// `listDevicesSeenBefore` is a collection group query on `devices.lastSeenAt`, which needs a
/// collection group index (or a single-field index exemption with scope "Collection group") in
/// `firestore.indexes.json`.
///
/// Only checked by compiling it against the `google_cloud_firestore` version fpk resolves. No test
/// runs it against Firestore: the Firestore emulator is the place it runs for real.
class FirestoreDeviceRegistrationStore implements DeviceRegistrationStore {
  FirestoreDeviceRegistrationStore(this._firestore);

  final Firestore _firestore;

  @override
  Future<List<DeviceRegistration>> listDevices(String uid) async {
    final snapshot = await _firestore
        .collection(devicesCollectionPath(uid))
        .get();
    return [
      for (final doc in snapshot.docs) DeviceRegistration.fromJson(doc.data()),
    ];
  }

  @override
  Future<List<UserDevice>> listDevicesSeenBefore(DateTime cutoff) async {
    final snapshot = await _firestore
        .collectionGroup('devices')
        .where('lastSeenAt', WhereFilter.lessThan, Timestamp.fromDate(cutoff))
        .get();
    return [
      for (final doc in snapshot.docs)
        // users/{uid}/devices/{installId}
        if (doc.ref.parent.parent?.parent.id == 'users')
          UserDevice(
            doc.ref.parent.parent!.id,
            DeviceRegistration.fromJson(doc.data()),
          ),
    ];
  }

  @override
  Future<void> deleteDevice(String uid, String installId) =>
      _firestore.doc(devicePath(uid, installId)).delete();
}
