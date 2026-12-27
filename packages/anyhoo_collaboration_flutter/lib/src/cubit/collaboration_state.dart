import 'package:anyhoo_collaboration_models/anyhoo_collaboration_models.dart';
import 'package:equatable/equatable.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'collaboration_state.freezed.dart';

enum CollaborationAction { copy, qrCode }

class CollaborationState extends Equatable {
  const CollaborationState({this.data, this.errorMessage, this.isLoading = false, this.isCollaborated = false});

  final CollaborationStateData? data;
  final String? errorMessage;
  final bool isLoading;

  /// Whether the document is currently set as collaborative.
  final bool isCollaborated;

  @override
  List<Object?> get props => [data, errorMessage, isLoading, isCollaborated];
}

@freezed
sealed class CollaborationStateData with _$CollaborationStateData {
  factory CollaborationStateData.loadedItem(CollaborativeDocument document) = CollaborationStateDataLoadedItem;
  factory CollaborationStateData.creatingLink(CollaborativeDocument document, CollaborationRole role) =
      CollaborationStateDataCreatingLink;
  factory CollaborationStateData.linkCreated(
    String link,
    CollaborationAction? action, {
    required CollaborationRole role,
  }) = CollaborationStateDataLinkCreated;
}
