import 'dart:async';

import 'package:anyhoo_notifications/src/device_registration_repository.dart';
import 'package:anyhoo_notifications/src/install_id_store.dart';
import 'package:anyhoo_notifications/src/notification_service.dart';
import 'package:anyhoo_notifications_models/anyhoo_notifications_models.dart';
import 'package:logging/logging.dart';

final _log = Logger('NotificationRegistrar');

/// Keeps this install's [DeviceRegistration] in Firestore up to date for the signed-in
/// user: written when permission is granted, updated on token refresh, `lastSeenAt`
/// touched at most once a day, deleted on sign-out.
///
/// **Call [unregister] before signing out.** After sign-out the Firestore rules no
/// longer let the app delete the document. [bindToAuth] also unregisters when the user
/// goes null, but only as a best effort for that reason. Either way the token is
/// deleted, so a document that is left behind points at a token that no longer works
/// and the sender removes it.
class NotificationRegistrar {
  NotificationRegistrar({
    required this._service,
    required this._repository,
    required this._installIds,
    required this.appVersion,
    required this.platform,
    required this.locale,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  /// How often `lastSeenAt` is written when nothing else changed.
  static const touchInterval = Duration(days: 1);

  final NotificationService _service;
  final DeviceRegistrationRepository _repository;
  final InstallIdStore _installIds;
  final DateTime Function() _now;

  final String appVersion;
  final DevicePlatform platform;

  /// The device language as a BCP 47 tag, read each time it is written.
  final String Function() locale;

  String? _uid;
  StreamSubscription<String>? _refreshSub;
  StreamSubscription<String?>? _authSub;

  /// The user this install is registered for, or null.
  String? get uid => _uid;

  /// This install's stored registration, or null when there is none.
  Future<DeviceRegistration?> currentRegistration() async {
    final uid = _uid;
    if (uid == null) return null;
    return _repository.get(uid, await _installIds.getOrCreate());
  }

  /// Starts keeping [uid] registered. Safe to call again for the same user, for
  /// example on every app start. Switching to another user unregisters the first.
  /// Never throws: a failure is logged and tried again next time.
  Future<void> start(String uid) async {
    if (_uid != null && _uid != uid) await unregister();
    _uid = uid;
    await _refreshSub?.cancel();
    _refreshSub = _service.onTokenRefresh.listen(
      (token) => _guard(() => _write(token: token)),
    );
    await _guard(() => _sync());
  }

  /// Registers now if permission has just been granted. Call it after
  /// [NotificationService.requestPermission] returns.
  Future<void> syncRegistration() => _guard(() => _sync(force: true));

  /// The master toggle: stores whether this device should get pushes at all.
  Future<void> setNotificationsEnabled(bool enabled) =>
      _guard(() => _sync(force: true, notificationsEnabled: enabled));

  /// Deletes this install's registration and token. Call before signing out.
  Future<void> unregister() async {
    final uid = _uid;
    if (uid == null) return;
    await _refreshSub?.cancel();
    _refreshSub = null;
    _uid = null;
    await _guard(() async {
      await _repository.delete(uid, await _installIds.getOrCreate());
    });
    await _guard(_service.deleteToken);
  }

  /// Registers when [uids] emits a user and unregisters when it emits null.
  void bindToAuth(Stream<String?> uids) {
    _authSub?.cancel();
    _authSub = uids.listen((uid) {
      if (uid == null) {
        unregister();
      } else {
        start(uid);
      }
    });
  }

  Future<void> dispose() async {
    await _authSub?.cancel();
    await _refreshSub?.cancel();
  }

  Future<void> _sync({bool force = false, bool? notificationsEnabled}) async {
    final uid = _uid;
    if (uid == null) return;
    final status = await _service.getPermissionStatus();
    if (!status.canReceive) return;
    final token = await _service.getToken();
    if (token == null) return;
    final installId = await _installIds.getOrCreate();
    final existing = await _repository.get(uid, installId);

    final upToDate =
        existing != null &&
        existing.token == token &&
        existing.appVersion == appVersion &&
        existing.locale == locale() &&
        _now().difference(existing.lastSeenAt) < touchInterval;
    if (!force && notificationsEnabled == null && upToDate) return;

    await _write(
      token: token,
      installId: installId,
      existing: existing,
      notificationsEnabled: notificationsEnabled,
    );
  }

  Future<void> _write({
    required String token,
    String? installId,
    DeviceRegistration? existing,
    bool? notificationsEnabled,
  }) async {
    final uid = _uid;
    if (uid == null) return;
    final id = installId ?? await _installIds.getOrCreate();
    final previous = existing ?? await _repository.get(uid, id);
    final now = _now();
    await _repository.save(
      uid,
      DeviceRegistration(
        installId: id,
        token: token,
        platform: platform,
        appVersion: appVersion,
        locale: locale(),
        createdAt: previous?.createdAt ?? now,
        lastSeenAt: now,
        notificationsEnabled:
            notificationsEnabled ?? previous?.notificationsEnabled ?? true,
      ),
    );
  }

  Future<void> _guard(Future<void> Function() action) async {
    try {
      await action();
    } catch (e, stackTrace) {
      _log.warning('Notification registration step failed', e, stackTrace);
    }
  }
}
