import 'package:anyhoo_functions_core/anyhoo_functions_core.dart';
import 'package:anyhoo_notifications_functions/src/device_registration_store.dart';
import 'package:anyhoo_notifications_functions/src/fcm_client.dart';
import 'package:anyhoo_notifications_models/anyhoo_notifications_models.dart';

/// Why [NotificationSender.sendToUser] sent nothing, or null when it tried to.
enum SendSkipReason {
  /// The user turned this category off.
  categoryOff,

  /// The user has no device that can receive pushes (none registered, or all switched off).
  noDevices,
}

/// What one send did.
class SendSummary {
  const SendSummary({
    this.sent = 0,
    this.failed = 0,
    this.removed = 0,
    this.skipped,
  });

  /// Messages FCM accepted.
  final int sent;

  /// Messages FCM refused for a reason other than a dead token.
  final int failed;

  /// Registrations deleted because their token is dead.
  final int removed;

  final SendSkipReason? skipped;

  SendSummary operator +(SendSummary other) => SendSummary(
    sent: sent + other.sent,
    failed: failed + other.failed,
    removed: removed + other.removed,
    skipped: skipped ?? other.skipped,
  );
}

/// Sends a push to a user's devices, the way apps should: only for categories the user wants, only
/// to devices that are switched on, and removing registrations whose token FCM says is dead.
class NotificationSender {
  NotificationSender({
    required this._store,
    required this._devices,
    required this._fcm,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  /// FCM accepts at most this many messages per `sendEach`.
  static const batchSize = 500;

  /// Registrations not seen for this long are removed by [pruneStaleDevices] by default.
  static const defaultMaxAge = Duration(days: 60);

  final DocumentStore _store;
  final DeviceRegistrationStore _devices;
  final FcmClient _fcm;
  final DateTime Function() _now;

  /// Sends [message] to every device of [uid], unless the user has turned [category] off.
  ///
  /// [category] is required so an app cannot send without respecting the user's choice. It also
  /// picks the Android channel. A token FCM reports as unregistered or invalid deletes that
  /// device's registration; other failures keep it.
  Future<SendSummary> sendToUser(
    String uid,
    NotificationPayload message, {
    required NotificationCategory category,
  }) async {
    final preferencesData = await _store.getData(
      notificationPreferencesPath(uid),
    );
    final preferences = preferencesData == null
        ? const NotificationPreferences()
        : NotificationPreferences.fromJson(preferencesData);
    if (!preferences.isEnabled(category)) {
      return const SendSummary(skipped: SendSkipReason.categoryOff);
    }

    // One device per token: a token that appears twice would be sent the same push twice.
    final byToken = <String, DeviceRegistration>{};
    for (final device in await _devices.listDevices(uid)) {
      if (device.notificationsEnabled) byToken[device.token] = device;
    }
    if (byToken.isEmpty) {
      return const SendSummary(skipped: SendSkipReason.noDevices);
    }

    final devices = byToken.values.toList();
    final data = message.toRemoteMessageData();
    var summary = const SendSummary();
    for (var start = 0; start < devices.length; start += batchSize) {
      final batch = devices.skip(start).take(batchSize).toList();
      final results = await _fcm.sendEach([
        for (final device in batch)
          FcmMessage(
            token: device.token,
            data: data,
            title: message.title,
            body: message.body,
            channelId: category.channelId,
          ),
      ]);
      for (var i = 0; i < batch.length; i++) {
        final failure = results[i].failure;
        if (failure == null) {
          summary += const SendSummary(sent: 1);
        } else if (failure.tokenIsDead) {
          await _devices.deleteDevice(uid, batch[i].installId);
          summary += const SendSummary(removed: 1);
        } else {
          summary += const SendSummary(failed: 1);
        }
      }
    }
    return summary;
  }

  /// [sendToUser] for each of [uids], for example the members of a club. Users are handled one
  /// after the other.
  Future<SendSummary> sendToUsers(
    Iterable<String> uids,
    NotificationPayload message, {
    required NotificationCategory category,
  }) async {
    var summary = const SendSummary();
    for (final uid in uids.toSet()) {
      summary += await sendToUser(uid, message, category: category);
    }
    return summary;
  }

  /// Deletes registrations not seen for [maxAge] (60 days by default) and returns how many.
  /// Call it from one scheduled function. Apps keep `lastSeenAt` fresh at most once a day, so an
  /// install that is opened now and then is never removed; one that is gone for good is.
  Future<int> pruneStaleDevices({Duration maxAge = defaultMaxAge}) async {
    final stale = await _devices.listDevicesSeenBefore(_now().subtract(maxAge));
    for (final device in stale) {
      await _devices.deleteDevice(device.uid, device.registration.installId);
    }
    return stale.length;
  }
}
