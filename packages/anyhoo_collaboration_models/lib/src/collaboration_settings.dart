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

    /// People who can read this document because they are members of an event
    /// that has it on its menu, by event id. Written only by Cloud Functions,
    /// so the access can be taken away again when the document leaves the menu
    /// or the person leaves the event. Not the same as [roles]: nobody here can edit.
    /// Apps that do not have this idea can ignore it; it defaults to empty.
    @Default({}) Map<String, List<UserId>> grantedByEvents,
  }) = _CollaborationSettings;

  factory CollaborationSettings.fromJson(Map<String, dynamic> json) => _$CollaborationSettingsFromJson(json);
}

Object? _readIsCollaborative(Map<dynamic, dynamic> json, String key) => json[key] ?? json['isShared'];

String collaborationSettingsCollection(String collection, String id) => '$collection/$id/collaboration';

String collaborationSettingsPath(String collection, String id) =>
    '${collaborationSettingsCollection(collection, id)}/info';
