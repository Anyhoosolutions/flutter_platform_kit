/// The Admin SDK adapter for `FcmClient`. Kept out of the main library so code that only needs the
/// sender and a fake client does not import `firebase_admin_sdk`.
library;

export 'src/admin_fcm_client.dart';
