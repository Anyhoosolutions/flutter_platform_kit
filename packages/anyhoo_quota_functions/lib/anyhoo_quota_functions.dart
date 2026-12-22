/// Per-user and global quotas for Cloud Functions written in Dart.
///
/// `requireFirebaseUid` imports the Admin SDK, so it is in
/// `package:anyhoo_quota_functions/request_auth.dart`. Code that only charges quota (and its tests)
/// does not need it.
library;

export 'src/quota_service.dart';
export 'src/quota_types.dart';
