import 'package:anyhoo_collaboration_models/src/collaborative_document.dart';
import 'package:anyhoo_collaboration_models/src/typedefs.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'collaborative_document_impl.freezed.dart';
part 'collaborative_document_impl.g.dart';

/// The few fields of a document that collaboration cares about. Cloud Functions
/// read any collection through this, whatever else the document holds.
@freezed
abstract class CollaborativeDocumentImpl
    with _$CollaborativeDocumentImpl
    implements CollaborativeDocument {
  const factory CollaborativeDocumentImpl({
    required String id,
    required UserId ownerId,
    required String title,
    @Default(null) String? description,
    required String ownerName,
    required String collection,
    required List<UserId> accessIds,
  }) = _CollaborativeDocumentImpl;

  factory CollaborativeDocumentImpl.fromJson(Map<String, dynamic> json) =>
      _$CollaborativeDocumentImplFromJson(json);
}
