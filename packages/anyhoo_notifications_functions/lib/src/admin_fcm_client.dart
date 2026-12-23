import 'package:anyhoo_notifications_functions/src/fcm_client.dart';
import 'package:firebase_admin_sdk/messaging.dart' as admin;

/// An [FcmClient] over the Dart Admin SDK's `messaging().sendEach`.
///
/// ```dart
/// final fcm = AdminFcmClient(firebase.adminApp.messaging());
/// ```
///
/// Only checked by compiling it against the `firebase_admin_sdk` version fpk resolves. No test
/// sends through FCM: that has to be tried against a real project and a real device token.
class AdminFcmClient implements FcmClient {
  AdminFcmClient(this._messaging);

  final admin.Messaging _messaging;

  @override
  Future<List<FcmSendResult>> sendEach(List<FcmMessage> messages) async {
    final response = await _messaging.sendEach([
      for (final m in messages) _toAdmin(m),
    ]);
    return [for (final r in response.responses) _toResult(r)];
  }

  admin.Message _toAdmin(FcmMessage message) {
    final hasText = message.title != null || message.body != null;
    return admin.TokenMessage(
      token: message.token,
      data: message.data,
      notification: hasText
          ? admin.Notification(title: message.title, body: message.body)
          : null,
      android: message.channelId == null
          ? null
          : admin.AndroidConfig(
              notification: admin.AndroidNotification(
                channelId: message.channelId,
              ),
            ),
    );
  }

  FcmSendResult _toResult(admin.SendResponse response) {
    if (response.success) return const FcmSendResult.success();
    final error = response.error;
    if (error is admin.FirebaseMessagingAdminException) {
      switch (error.errorCode) {
        case admin.MessagingClientErrorCode.registrationTokenNotRegistered:
          return const FcmSendResult.failure(FcmFailure.unregistered);
        case admin.MessagingClientErrorCode.invalidRegistrationToken:
          return const FcmSendResult.failure(FcmFailure.invalidToken);
        default:
          break;
      }
    }
    return const FcmSendResult.failure(FcmFailure.other);
  }
}
