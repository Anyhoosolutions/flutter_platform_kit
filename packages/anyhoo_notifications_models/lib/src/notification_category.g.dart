// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'notification_category.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_NotificationCategory _$NotificationCategoryFromJson(
  Map<String, dynamic> json,
) => _NotificationCategory(
  id: json['id'] as String,
  defaultEnabled: json['defaultEnabled'] as bool? ?? true,
  channelId: json['channelId'] as String?,
);

Map<String, dynamic> _$NotificationCategoryToJson(
  _NotificationCategory instance,
) => <String, dynamic>{
  'id': instance.id,
  'defaultEnabled': instance.defaultEnabled,
  'channelId': instance.channelId,
};
