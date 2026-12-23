import 'package:anyhoo_notifications/src/notification_channel_spec.dart';
import 'package:anyhoo_notifications/src/notification_permission_status.dart';
import 'package:anyhoo_notifications_models/anyhoo_notifications_models.dart';

/// Everything the app needs from the platform's push system, behind one interface.
///
/// `FirebaseMessaging` is a singleton with no fake, so code talks to this instead.
/// Use [FirebaseNotificationService] in the app and `FakeNotificationService` in
/// fake-data mode and tests.
abstract class NotificationService {
  /// Creates the Android channels and starts listening for messages. Call once at
  /// start. It never asks for permission: the app decides when (see [requestPermission]).
  Future<void> initialize({List<NotificationChannelSpec> channels = const []});

  Future<NotificationPermissionStatus> getPermissionStatus();

  /// Asks the user. iOS prompts only once, so call this after the user has seen why
  /// pushes are useful, or from a settings toggle, not on start. On Android 13 and
  /// later this is the `POST_NOTIFICATIONS` prompt.
  Future<NotificationPermissionStatus> requestPermission();

  /// Opens the system settings page for this app, for when permission was denied.
  Future<void> openSystemSettings();

  /// The current FCM token, or null when there is none (no permission, no Play services).
  Future<String?> getToken();

  Stream<String> get onTokenRefresh;

  /// Invalidates the current token, so pushes sent to it stop arriving.
  Future<void> deleteToken();

  /// Messages that arrive while the app is open. On Android the service also shows
  /// them as a local notification; on iOS the system shows the banner.
  Stream<NotificationPayload> get onForegroundMessage;

  /// The user tapped a notification. Includes the one that cold-started the app, which
  /// is delivered to the first listener. The app maps the payload to a route.
  Stream<NotificationPayload> get onTap;
}
