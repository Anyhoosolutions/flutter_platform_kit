import 'package:anyhoo_collaboration_models/src/typedefs.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'collaboration_settings.freezed.dart';
part 'collaboration_settings.g.dart';

enum CollaborationRole { viewer, editor }

/// Stored at `{collection}/{id}/collaboration/info`. `accessIds` stays on the parent document.
@freezed
abstract class CollaborationSettings with _$CollaborationSettings {
  const CollaborationSettings._();

  const factory CollaborationSettings({
    /// Older ClubStack data called this `isShared`; both names are read, `isCollaborative` is written.
    @JsonKey(readValue: _readIsCollaborative) required bool isCollaborative,
    required Map<UserId, CollaborationRole> roles,
    @Default([]) List<UserId> blockedUserIds,

    /// People who can read this document through another document, by that
    /// document's id. For example, members of a club or event that includes it:
    /// `{'event-1': ['carol', 'dave']}`.
    ///
    /// Read-only: nobody listed here gets edit rights (see [roles]).
    /// Written only by Cloud Functions, so access can be removed again when the link
    /// ends (this document leaves the other one, or the person leaves it).
    /// Counts even when [isCollaborative] is false.
    /// Apps without this idea can ignore it; it defaults to empty.
    /// An earlier name for this field was `grantedByEvents`; both are read, `grantedBy` is written.
    @JsonKey(readValue: _readGrantedBy)
    @Default({})
    Map<String, List<UserId>> grantedBy,
  }) = _CollaborationSettings;

  factory CollaborationSettings.fromJson(Map<String, dynamic> json) =>
      _$CollaborationSettingsFromJson(json);
}

Object? _readIsCollaborative(Map<dynamic, dynamic> json, String key) =>
    json[key] ?? json['isShared'];

Object? _readGrantedBy(Map<dynamic, dynamic> json, String key) =>
    json[key] ?? json['grantedByEvents'];

String collaborationSettingsCollection(String collection, String id) =>
    '$collection/$id/collaboration';

String collaborationSettingsPath(String collection, String id) =>
    '${collaborationSettingsCollection(collection, id)}/info';
