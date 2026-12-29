// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'invite_code_accept.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_InviteAcceptance _$InviteAcceptanceFromJson(
  Map<String, dynamic> json,
) => _InviteAcceptance(
  id: json['id'] as String?,
  code: json['code'] as String,
  userId: json['userId'] as String,
  status: $enumDecode(_$InviteAcceptanceStatusEnumMap, json['status']),
  createdAt: const TimestampConverter().fromJson(json['createdAt'] as Object),
  updatedAt: const TimestampConverter().fromJson(json['updatedAt'] as Object),
  errorMessage: json['errorMessage'] as String?,
  collectionType: json['collectionType'] as String?,
  itemId: json['itemId'] as String?,
);

Map<String, dynamic> _$InviteAcceptanceToJson(_InviteAcceptance instance) =>
    <String, dynamic>{
      'id': instance.id,
      'code': instance.code,
      'userId': instance.userId,
      'status': _$InviteAcceptanceStatusEnumMap[instance.status]!,
      'createdAt': const TimestampConverter().toJson(instance.createdAt),
      'updatedAt': const TimestampConverter().toJson(instance.updatedAt),
      'errorMessage': instance.errorMessage,
      'collectionType': instance.collectionType,
      'itemId': instance.itemId,
    };

const _$InviteAcceptanceStatusEnumMap = {
  InviteAcceptanceStatus.pending: 'pending',
  InviteAcceptanceStatus.completed: 'completed',
  InviteAcceptanceStatus.failed: 'failed',
};
