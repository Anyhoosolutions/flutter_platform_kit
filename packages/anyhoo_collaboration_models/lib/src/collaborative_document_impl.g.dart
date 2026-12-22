// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'collaborative_document_impl.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_CollaborativeDocumentImpl _$CollaborativeDocumentImplFromJson(
  Map<String, dynamic> json,
) => _CollaborativeDocumentImpl(
  id: json['id'] as String,
  ownerId: json['ownerId'] as String,
  title: json['title'] as String,
  description: json['description'] as String? ?? null,
  ownerName: json['ownerName'] as String,
  collection: json['collection'] as String,
  accessIds: (json['accessIds'] as List<dynamic>)
      .map((e) => e as String)
      .toList(),
);

Map<String, dynamic> _$CollaborativeDocumentImplToJson(
  _CollaborativeDocumentImpl instance,
) => <String, dynamic>{
  'id': instance.id,
  'ownerId': instance.ownerId,
  'title': instance.title,
  'description': instance.description,
  'ownerName': instance.ownerName,
  'collection': instance.collection,
  'accessIds': instance.accessIds,
};
