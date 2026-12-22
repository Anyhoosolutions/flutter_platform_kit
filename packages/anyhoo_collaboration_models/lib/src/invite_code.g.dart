// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'invite_code.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_InviteCode _$InviteCodeFromJson(Map<String, dynamic> json) => _InviteCode(
  code: json['code'] as String,
  targetDocId: json['targetDocId'] as String,
  targetCollection: json['targetCollection'] as String,
  permission: $enumDecode(_$CollaborationRoleEnumMap, json['permission']),
  previewData: PreviewData.fromJson(
    json['previewData'] as Map<String, dynamic>,
  ),
  createdById: json['createdById'] as String,
  expiresAt: const TimestampConverter().fromJson(json['expiresAt'] as Object),
  isSingleUse: json['isSingleUse'] as bool,
  usedCount: (json['usedCount'] as num).toInt(),
  createdAt: const TimestampConverter().fromJson(json['createdAt'] as Object),
  updatedAt: const TimestampConverter().fromJson(json['updatedAt'] as Object),
);

Map<String, dynamic> _$InviteCodeToJson(_InviteCode instance) =>
    <String, dynamic>{
      'code': instance.code,
      'targetDocId': instance.targetDocId,
      'targetCollection': instance.targetCollection,
      'permission': _$CollaborationRoleEnumMap[instance.permission]!,
      'previewData': instance.previewData.toJson(),
      'createdById': instance.createdById,
      'expiresAt': const TimestampConverter().toJson(instance.expiresAt),
      'isSingleUse': instance.isSingleUse,
      'usedCount': instance.usedCount,
      'createdAt': const TimestampConverter().toJson(instance.createdAt),
      'updatedAt': const TimestampConverter().toJson(instance.updatedAt),
    };

const _$CollaborationRoleEnumMap = {
  CollaborationRole.viewer: 'viewer',
  CollaborationRole.editor: 'editor',
};

_PreviewData _$PreviewDataFromJson(Map<String, dynamic> json) => _PreviewData(
  title: json['title'] as String,
  description: json['description'] as String,
  ownerDisplayName: json['ownerDisplayName'] as String,
);

Map<String, dynamic> _$PreviewDataToJson(_PreviewData instance) =>
    <String, dynamic>{
      'title': instance.title,
      'description': instance.description,
      'ownerDisplayName': instance.ownerDisplayName,
    };
