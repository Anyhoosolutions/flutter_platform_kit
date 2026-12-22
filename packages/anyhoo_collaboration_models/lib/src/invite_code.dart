import 'package:anyhoo_collaboration_models/src/collaboration_settings.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:anyhoo_firestore_converters/anyhoo_firestore_converters.dart';

part 'invite_code.freezed.dart';
part 'invite_code.g.dart';

@freezed
abstract class InviteCode with _$InviteCode {
  const factory InviteCode({
    required String code,
    required String targetDocId,
    required String targetCollection,
    required CollaborationRole permission,
    required PreviewData previewData,
    required String createdById,
    @TimestampConverter() required DateTime expiresAt,
    required bool isSingleUse,
    required int usedCount,
    @TimestampConverter() required DateTime createdAt,
    @TimestampConverter() required DateTime updatedAt,
  }) = _InviteCode;

  factory InviteCode.fromJson(Map<String, dynamic> json) =>
      _$InviteCodeFromJson(json);
}

@freezed
abstract class PreviewData with _$PreviewData {
  const factory PreviewData({
    required String title,
    required String description,
    required String ownerDisplayName,
  }) = _PreviewData;

  factory PreviewData.fromJson(Map<String, dynamic> json) =>
      _$PreviewDataFromJson(json);
}
