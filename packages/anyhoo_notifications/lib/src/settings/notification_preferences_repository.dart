import 'package:anyhoo_firebase/anyhoo_firebase.dart';
import 'package:anyhoo_notifications_models/anyhoo_notifications_models.dart';

/// Reads and writes which categories a user wants pushes for.
abstract class NotificationPreferencesRepository {
  /// Returns empty preferences (every category at its default) when none are stored.
  Future<NotificationPreferences> get(String uid);

  Future<void> save(String uid, NotificationPreferences preferences);
}

/// Stores preferences at `users/{uid}/settings/notifications`.
class FirestoreNotificationPreferencesRepository
    implements NotificationPreferencesRepository {
  FirestoreNotificationPreferencesRepository({required this._firestoreService});

  final FirestoreService _firestoreService;

  @override
  Future<NotificationPreferences> get(String uid) async {
    final json = await _firestoreService.getDocument(
      notificationPreferencesPath(uid),
    );
    return json == null
        ? const NotificationPreferences()
        : NotificationPreferences.fromJson(json);
  }

  @override
  Future<void> save(String uid, NotificationPreferences preferences) async {
    await _firestoreService.addDocument(
      path: notificationSettingsCollectionPath(uid),
      docId: 'notifications',
      data: preferences.toJson(),
    );
  }
}

/// Keeps preferences in memory, for fake-data mode and tests.
class InMemoryNotificationPreferencesRepository
    implements NotificationPreferencesRepository {
  final Map<String, NotificationPreferences> _byUid = {};

  @override
  Future<NotificationPreferences> get(String uid) async =>
      _byUid[uid] ?? const NotificationPreferences();

  @override
  Future<void> save(String uid, NotificationPreferences preferences) async {
    _byUid[uid] = preferences;
  }
}
