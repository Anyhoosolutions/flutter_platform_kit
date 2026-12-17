// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'collaboration_settings.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_CollaborationSettings _$CollaborationSettingsFromJson(
  Map<String, dynamic> json,
) => _CollaborationSettings(
  isCollaborative: _readIsCollaborative(json, 'isCollaborative') as bool,
  roles: (json['roles'] as Map<String, dynamic>).map(
    (k, e) => MapEntry(k, $enumDecode(_$CollaborationRoleEnumMap, e)),
  ),
  blockedUserIds:
      (json['blockedUserIds'] as List<dynamic>?)
          ?.map((e) => e as String)
          .toList() ??
      const [],
  grantedByEvents:
      (json['grantedByEvents'] as Map<String, dynamic>?)?.map(
        (k, e) =>
            MapEntry(k, (e as List<dynamic>).map((e) => e as String).toList()),
      ) ??
      const {},
);

Map<String, dynamic> _$CollaborationSettingsToJson(
  _CollaborationSettings instance,
) => <String, dynamic>{
  'isCollaborative': instance.isCollaborative,
  'roles': instance.roles.map(
    (k, e) => MapEntry(k, _$CollaborationRoleEnumMap[e]!),
  ),
  'blockedUserIds': instance.blockedUserIds,
  'grantedByEvents': instance.grantedByEvents,
};

const _$CollaborationRoleEnumMap = {
  CollaborationRole.viewer: 'viewer',
  CollaborationRole.editor: 'editor',
};
