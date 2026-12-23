/// Firestore paths for notification data. Shared by the app and Cloud Functions.
library;

/// `users/{uid}/devices`
String devicesCollectionPath(String uid) => 'users/$uid/devices';

/// `users/{uid}/devices/{installId}`
String devicePath(String uid, String installId) =>
    '${devicesCollectionPath(uid)}/$installId';

/// `users/{uid}/settings`
String notificationSettingsCollectionPath(String uid) => 'users/$uid/settings';

/// `users/{uid}/settings/notifications`
String notificationPreferencesPath(String uid) =>
    '${notificationSettingsCollectionPath(uid)}/notifications';
