import 'package:firebase_messaging/firebase_messaging.dart';

/// Register this in `main` before `runApp`:
///
/// ```dart
/// FirebaseMessaging.onBackgroundMessage(anyhooBackgroundMessageHandler);
/// ```
///
/// Firebase needs a top-level function for background messages. This one has no app
/// logic on purpose. With a `notification` block in the message the system shows it
/// by itself; data-only messages are the app's choice, and an app that needs work
/// done in the background writes its own handler.
@pragma('vm:entry-point')
Future<void> anyhooBackgroundMessageHandler(RemoteMessage message) async {}
