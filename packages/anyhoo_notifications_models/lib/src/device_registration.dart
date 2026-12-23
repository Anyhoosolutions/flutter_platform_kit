import 'package:anyhoo_firestore_converters/anyhoo_firestore_converters.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'device_registration.freezed.dart';
part 'device_registration.g.dart';

enum DevicePlatform { android, ios, web }

/// One app install that can receive pushes. Stored at `users/{uid}/devices/{installId}`.
///
/// The document id is the install id, not the token, so a token refresh updates
/// this document instead of leaving a stale one behind.
@freezed
abstract class DeviceRegistration with _$DeviceRegistration {
  const factory DeviceRegistration({
    /// Generated once per install and kept on the device. Also the document id.
    required String installId,

    /// The current FCM registration token.
    required String token,
    required DevicePlatform platform,
    required String appVersion,

    /// BCP 47 language tag, for example `sv-SE`.
    required String locale,
    @TimestampConverter() required DateTime createdAt,

    /// Updated by the app at most once a day. A registration that has not been seen
    /// for a long time is considered stale and can be removed.
    @TimestampConverter() required DateTime lastSeenAt,

    /// Whether the user wants pushes on this device at all (the master toggle).
    @Default(true) bool notificationsEnabled,
  }) = _DeviceRegistration;

  factory DeviceRegistration.fromJson(Map<String, dynamic> json) =>
      _$DeviceRegistrationFromJson(json);
}
