import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:anyhoo_firestore_converters/anyhoo_firestore_converters.dart';

part 'invite_code_accept.freezed.dart';
part 'invite_code_accept.g.dart';

enum InviteAcceptanceStatus { pending, completed, failed }

@freezed
abstract class InviteAcceptance with _$InviteAcceptance {
  const factory InviteAcceptance({
    required String? id,
    required String code,
    required String userId,
    required InviteAcceptanceStatus status,
    @TimestampConverter() required DateTime createdAt,
    @TimestampConverter() required DateTime updatedAt,

    String? errorMessage, // Populated on failure (e.g., "Expired")

    String? collectionType, // Populated by Cloud Function on success
    String? itemId, // Populated by Cloud Function on success
  }) = _InviteAcceptance;

  factory InviteAcceptance.fromJson(Map<String, dynamic> json) =>
      _$InviteAcceptanceFromJson(json);
}
