import 'package:anyhoo_notifications/src/device_registration_repository.dart';
import 'package:anyhoo_notifications/src/fake_notification_service.dart';
import 'package:anyhoo_notifications/src/notification_registrar.dart';
import 'package:anyhoo_notifications/src/notification_service.dart';
import 'package:anyhoo_notifications/src/settings/notification_preferences_repository.dart';
import 'package:anyhoo_notifications_models/anyhoo_notifications_models.dart';
import 'package:flutter/foundation.dart';

/// Everything an app needs for push notifications, as `NotificationsFeature` provides it: the service, the stored
/// choices per category and, once the feature has started, the registrar.
///
/// Read it with `context.read<PushNotifications>()`.
class PushNotifications {
  PushNotifications({
    required this.service,
    required this.preferences,
    required this.deviceRegistrations,
    required this.categories,
    this.registrar,
  });

  /// Nothing real: for fake data, tests, and platforms without push support.
  PushNotifications.fake({this.categories = const []})
    : service = FakeNotificationService(),
      preferences = InMemoryNotificationPreferencesRepository(),
      deviceRegistrations = InMemoryDeviceRegistrationRepository(),
      registrar = null;

  final NotificationService service;
  final NotificationPreferencesRepository preferences;
  final DeviceRegistrationRepository deviceRegistrations;

  /// The app's event types, in the order Settings shows them.
  final List<NotificationCategory> categories;

  /// Keeps this install registered for whoever is signed in. Null where notifications are not set up (fake data, web,
  /// desktop), and for the moment between the app starting and the registrar being made, so the Settings card is hidden
  /// until then.
  NotificationRegistrar? registrar;

  /// Push is set up for Android and iOS. Web needs a service worker with the Firebase config
  /// (`firebase-messaging-sw.js`), and desktop has no registration model, so both stay off until an app adds them.
  static bool get supported =>
      !kIsWeb && (defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS);
}
