import 'dart:async';

import 'package:anyhoo_notifications/src/notification_channel_spec.dart';
import 'package:anyhoo_notifications/src/notification_permission_status.dart';
import 'package:anyhoo_notifications/src/notification_service.dart';
import 'package:anyhoo_notifications_models/anyhoo_notifications_models.dart';

/// A [NotificationService] with no platform behind it, for fake-data mode and tests.
class FakeNotificationService implements NotificationService {
  FakeNotificationService({
    this.status = NotificationPermissionStatus.unknown,
    this.token = 'fake-token',
    this.grantOnRequest = true,
  });

  NotificationPermissionStatus status;
  String? token;

  /// What [requestPermission] does: grant it, or deny it.
  bool grantOnRequest;

  bool initialized = false;
  List<NotificationChannelSpec> channels = const [];
  int requestCount = 0;
  int openSettingsCount = 0;
  int deleteTokenCount = 0;

  final _refresh = StreamController<String>.broadcast();
  final _foreground = StreamController<NotificationPayload>.broadcast();
  final _taps = StreamController<NotificationPayload>.broadcast();

  @override
  Future<void> initialize({
    List<NotificationChannelSpec> channels = const [],
  }) async {
    initialized = true;
    this.channels = channels;
  }

  @override
  Future<NotificationPermissionStatus> getPermissionStatus() async => status;

  @override
  Future<NotificationPermissionStatus> requestPermission() async {
    requestCount++;
    if (status == NotificationPermissionStatus.unknown) {
      status = grantOnRequest
          ? NotificationPermissionStatus.granted
          : NotificationPermissionStatus.denied;
    }
    return status;
  }

  @override
  Future<void> openSystemSettings() async => openSettingsCount++;

  @override
  Future<String?> getToken() async => status.canReceive ? token : null;

  @override
  Stream<String> get onTokenRefresh => _refresh.stream;

  @override
  Future<void> deleteToken() async {
    deleteTokenCount++;
    // Like FCM: the old token is dead and the next getToken makes a new one.
    token = 'fake-token-$deleteTokenCount';
  }

  @override
  Stream<NotificationPayload> get onForegroundMessage => _foreground.stream;

  @override
  Stream<NotificationPayload> get onTap => _taps.stream;

  /// Test helpers: pretend the platform delivered something.
  void emitTokenRefresh(String newToken) {
    token = newToken;
    _refresh.add(newToken);
  }

  void emitForegroundMessage(NotificationPayload payload) =>
      _foreground.add(payload);

  void emitTap(NotificationPayload payload) => _taps.add(payload);

  Future<void> dispose() async {
    await _refresh.close();
    await _foreground.close();
    await _taps.close();
  }
}
