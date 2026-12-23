import 'dart:async';
import 'dart:convert';

import 'package:anyhoo_notifications/src/notification_channel_spec.dart';
import 'package:anyhoo_notifications/src/notification_permission_status.dart';
import 'package:anyhoo_notifications/src/notification_service.dart';
import 'package:anyhoo_notifications_models/anyhoo_notifications_models.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:logging/logging.dart';

final _log = Logger('FirebaseNotificationService');

/// [NotificationService] on `firebase_messaging` and `flutter_local_notifications`.
///
/// Not covered by unit tests: both plugins are singletons with no fake. Delivery has to
/// be tried on a device.
class FirebaseNotificationService implements NotificationService {
  FirebaseNotificationService({
    FirebaseMessaging? messaging,
    FlutterLocalNotificationsPlugin? localNotifications,
    this.openSettings,
    this.androidSmallIcon = '@mipmap/ic_launcher',
  }) : _messaging = messaging ?? FirebaseMessaging.instance,
       _local = localNotifications ?? FlutterLocalNotificationsPlugin();

  final FirebaseMessaging _messaging;
  final FlutterLocalNotificationsPlugin _local;

  /// Opens this app's page in the system settings, for example `openAppSettings` from
  /// `permission_handler`. A callback so this package needs no extra plugin.
  final Future<void> Function()? openSettings;

  /// Android drawable used for notifications shown while the app is open.
  final String androidSmallIcon;

  final _foreground = StreamController<NotificationPayload>.broadcast();
  final _taps = StreamController<NotificationPayload>.broadcast();
  final List<StreamSubscription<dynamic>> _subscriptions = [];
  List<NotificationChannelSpec> _channels = const [];
  NotificationPayload? _coldStartTap;
  int _localId = 0;

  @override
  Future<void> initialize({
    List<NotificationChannelSpec> channels = const [],
  }) async {
    _channels = channels;

    // iOS: show banners for messages that arrive while the app is open.
    await _messaging.setForegroundNotificationPresentationOptions(
      alert: true,
      badge: true,
      sound: true,
    );

    // Permission is never requested here: the app decides when.
    await _local.initialize(
      InitializationSettings(
        android: AndroidInitializationSettings(androidSmallIcon),
        iOS: const DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
      onDidReceiveNotificationResponse: (response) {
        final payload = _decodeLocalPayload(response.payload);
        if (payload != null) _taps.add(payload);
      },
    );

    final android = _local
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    for (final channel in channels) {
      await android?.createNotificationChannel(
        AndroidNotificationChannel(
          channel.id,
          channel.name,
          description: channel.description,
          importance: channel.highImportance
              ? Importance.high
              : Importance.defaultImportance,
        ),
      );
    }

    _subscriptions
      ..add(FirebaseMessaging.onMessage.listen(_onMessage))
      ..add(
        FirebaseMessaging.onMessageOpenedApp.listen(
          (message) => _emitTap(message),
        ),
      );

    final initial = await _messaging.getInitialMessage();
    if (initial != null) {
      _coldStartTap = NotificationPayload.fromRemoteMessageData(initial.data);
    }
  }

  @override
  Future<NotificationPermissionStatus> getPermissionStatus() async =>
      _map((await _messaging.getNotificationSettings()).authorizationStatus);

  @override
  Future<NotificationPermissionStatus> requestPermission() async =>
      _map((await _messaging.requestPermission()).authorizationStatus);

  @override
  Future<void> openSystemSettings() async => openSettings?.call();

  @override
  Future<String?> getToken() async {
    try {
      return await _messaging.getToken();
    } catch (e, stackTrace) {
      // No Play services, or APNs token not ready yet.
      _log.warning('getToken failed', e, stackTrace);
      return null;
    }
  }

  @override
  Stream<String> get onTokenRefresh => _messaging.onTokenRefresh;

  @override
  Future<void> deleteToken() => _messaging.deleteToken();

  @override
  Stream<NotificationPayload> get onForegroundMessage => _foreground.stream;

  @override
  Stream<NotificationPayload> get onTap async* {
    final cold = _coldStartTap;
    if (cold != null) {
      _coldStartTap = null;
      yield cold;
    }
    yield* _taps.stream;
  }

  Future<void> dispose() async {
    for (final sub in _subscriptions) {
      await sub.cancel();
    }
    await _foreground.close();
    await _taps.close();
  }

  void _onMessage(RemoteMessage message) {
    final payload = _payloadOf(message);
    if (payload == null) return;
    _foreground.add(payload);
    // iOS shows its own banner. Android does not show anything while the app is open.
    if (defaultTargetPlatform == TargetPlatform.android) {
      _showLocal(message, payload);
    }
  }

  void _emitTap(RemoteMessage message) {
    final payload = NotificationPayload.fromRemoteMessageData(message.data);
    if (payload != null) _taps.add(payload);
  }

  /// Text from the message's notification block wins over the data keys.
  NotificationPayload? _payloadOf(RemoteMessage message) {
    final payload = NotificationPayload.fromRemoteMessageData(message.data);
    if (payload == null) return null;
    final notification = message.notification;
    if (notification == null) return payload;
    return NotificationPayload(
      type: payload.type,
      data: payload.data,
      title: notification.title ?? payload.title,
      body: notification.body ?? payload.body,
    );
  }

  Future<void> _showLocal(
    RemoteMessage message,
    NotificationPayload payload,
  ) async {
    if (payload.title == null && payload.body == null) return;
    final channelId = _channelFor(payload.type);
    try {
      await _local.show(
        _localId++,
        payload.title,
        payload.body,
        NotificationDetails(
          android: AndroidNotificationDetails(
            channelId.id,
            channelId.name,
            channelDescription: channelId.description,
            importance: channelId.highImportance
                ? Importance.high
                : Importance.defaultImportance,
            priority: Priority.high,
            icon: androidSmallIcon,
          ),
        ),
        payload: jsonEncode(payload.toRemoteMessageData()),
      );
    } catch (e, stackTrace) {
      _log.warning('Could not show a foreground notification', e, stackTrace);
    }
  }

  /// The channel for [type], falling back to the first one the app declared.
  NotificationChannelSpec _channelFor(String type) {
    for (final channel in _channels) {
      if (channel.id == type) return channel;
    }
    return _channels.isNotEmpty
        ? _channels.first
        : const NotificationChannelSpec(id: 'default', name: 'Notifications');
  }

  NotificationPayload? _decodeLocalPayload(String? raw) {
    if (raw == null) return null;
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return NotificationPayload.fromRemoteMessageData(decoded);
    } catch (_) {
      return null;
    }
  }

  NotificationPermissionStatus _map(
    AuthorizationStatus status,
  ) => switch (status) {
    AuthorizationStatus.authorized => NotificationPermissionStatus.granted,
    AuthorizationStatus.provisional => NotificationPermissionStatus.provisional,
    AuthorizationStatus.denied || AuthorizationStatus.deniedPermanently =>
      NotificationPermissionStatus.denied,
    AuthorizationStatus.notDetermined => NotificationPermissionStatus.unknown,
  };
}
