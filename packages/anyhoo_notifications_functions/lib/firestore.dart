/// The Firestore adapter for `DeviceRegistrationStore`. Kept out of the main library so code that
/// only needs the sender and the in-memory store does not import `google_cloud_firestore`.
library;

export 'src/firestore_device_registration_store.dart';
