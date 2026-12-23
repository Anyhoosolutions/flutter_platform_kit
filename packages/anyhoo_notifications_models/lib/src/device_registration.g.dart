// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'device_registration.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_DeviceRegistration _$DeviceRegistrationFromJson(
  Map<String, dynamic> json,
) => _DeviceRegistration(
  installId: json['installId'] as String,
  token: json['token'] as String,
  platform: $enumDecode(_$DevicePlatformEnumMap, json['platform']),
  appVersion: json['appVersion'] as String,
  locale: json['locale'] as String,
  createdAt: const TimestampConverter().fromJson(json['createdAt'] as Object),
  lastSeenAt: const TimestampConverter().fromJson(json['lastSeenAt'] as Object),
  notificationsEnabled: json['notificationsEnabled'] as bool? ?? true,
);

Map<String, dynamic> _$DeviceRegistrationToJson(_DeviceRegistration instance) =>
    <String, dynamic>{
      'installId': instance.installId,
      'token': instance.token,
      'platform': _$DevicePlatformEnumMap[instance.platform]!,
      'appVersion': instance.appVersion,
      'locale': instance.locale,
      'createdAt': const TimestampConverter().toJson(instance.createdAt),
      'lastSeenAt': const TimestampConverter().toJson(instance.lastSeenAt),
      'notificationsEnabled': instance.notificationsEnabled,
    };

const _$DevicePlatformEnumMap = {
  DevicePlatform.android: 'android',
  DevicePlatform.ios: 'ios',
  DevicePlatform.web: 'web',
};
