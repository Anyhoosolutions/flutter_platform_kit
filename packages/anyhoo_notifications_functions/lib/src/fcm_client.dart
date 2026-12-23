/// One push to one device token.
class FcmMessage {
  const FcmMessage({
    required this.token,
    required this.data,
    this.title,
    this.body,
    this.channelId,
  });

  final String token;

  /// Delivered to the app. Values are strings, as FCM requires.
  final Map<String, String> data;

  /// With a [title] or [body] the system shows the notification itself while the app is closed.
  final String? title;
  final String? body;

  /// Android channel for the notification.
  final String? channelId;
}

/// Why FCM refused a message.
enum FcmFailure {
  /// The token is no longer registered (app uninstalled, token deleted or expired).
  unregistered,

  /// The token is malformed.
  invalidToken,

  /// Anything else: quota, outage, bad payload. The registration is kept.
  other;

  /// Whether the registration this token belongs to should be removed.
  bool get tokenIsDead => this == unregistered || this == invalidToken;
}

class FcmSendResult {
  const FcmSendResult.success() : failure = null;
  const FcmSendResult.failure(FcmFailure this.failure);

  /// Null when the message was handed to FCM.
  final FcmFailure? failure;

  bool get success => failure == null;
}

/// Sends messages through FCM, as a seam so the sender can be tested with a fake.
/// Use `AdminFcmClient` from `package:anyhoo_notifications_functions/firebase_admin.dart` in a function.
abstract interface class FcmClient {
  /// Sends [messages] (at most 500) and returns one result per message, in the same order.
  Future<List<FcmSendResult>> sendEach(List<FcmMessage> messages);
}
