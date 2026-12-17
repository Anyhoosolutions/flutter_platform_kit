import 'package:anyhoo_collaboration_functions/src/document_store.dart';
import 'package:anyhoo_collaboration_models/anyhoo_collaboration_models.dart';

/// Rewrites `accessIds` on a document after `{collection}/{id}/collaboration/info` changes.
///
/// Rules only read `accessIds` on the document. Create already includes the owner.
/// This runs when collaboration flags, the block list, or roles change on the collaboration
/// document. Invite acceptance writes roles; this copies those users into
/// `accessIds` while the document is set as collaborative.
class SyncCollaborationAccessService {
  final DocumentStore store;

  SyncCollaborationAccessService({required this.store});

  Future<void> sync({
    required String path,
    required Map<String, dynamic>? before,
    required Map<String, dynamic>? after,
  }) async {
    if (after == null) {
      return;
    }

    final parentPath = parentPathForCollaborationSettings(path);
    final parent = await store.getDocument(parentPath, (data) => data);
    final ownerId = parent['ownerId'];
    if (ownerId is! String || ownerId.isEmpty) {
      return;
    }

    final currentAccess = _userIds(parent['accessIds']);
    final next = nextAccessIds(
      ownerId: ownerId,
      accessIds: currentAccess,
      before: _collaborationSettings(before),
      after: _collaborationSettings(after),
    );
    if (next == null) {
      return;
    }

    await store.updateDocument(parentPath, {'accessIds': next});
  }
}

/// `{collection}/{id}/collaboration/info` -> `{collection}/{id}`.
String parentPathForCollaborationSettings(String collaborationPath) {
  final parts = collaborationPath.split('/');
  if (parts.length < 3 || parts[parts.length - 2] != 'collaboration') {
    throw ArgumentError(
      'Expected a collaboration settings path, got $collaborationPath',
    );
  }
  return parts.sublist(0, parts.length - 2).join('/');
}

/// Returns the access list to store on the document, or null when no write is needed.
List<UserId>? nextAccessIds({
  required UserId ownerId,
  required List<UserId> accessIds,
  required CollaborationSettings? before,
  required CollaborationSettings? after,
}) {
  if (after == null) {
    return null;
  }

  final sharingChanged =
      before == null || before.isCollaborative != after.isCollaborative;
  final blockedChanged =
      before == null ||
      !_sameMembers(before.blockedUserIds, after.blockedUserIds);
  final rolesChanged = before == null || !_sameRoles(before.roles, after.roles);
  final grantsChanged =
      before == null ||
      !_sameGrants(before.grantedByEvents, after.grantedByEvents);
  if (!sharingChanged && !blockedChanged && !rolesChanged && !grantsChanged) {
    return null;
  }

  final blocked = after.blockedUserIds.toSet();
  // Access through an event does not depend on the document itself being shared.
  final viaEvents = {
    for (final users in after.grantedByEvents.values) ...users,
  };
  final List<UserId> next;
  if (!after.isCollaborative) {
    next = _unique([
      ownerId,
      ...viaEvents.where((userId) => !blocked.contains(userId)),
    ]);
  } else if (sharingChanged || rolesChanged || grantsChanged) {
    next = _unique([
      ownerId,
      for (final userId in after.roles.keys)
        if (!blocked.contains(userId)) userId,
      for (final userId in viaEvents)
        if (!blocked.contains(userId)) userId,
    ]);
  } else {
    next = _unique([
      ownerId,
      for (final userId in accessIds)
        if (!blocked.contains(userId)) userId,
    ]);
  }

  if (_sameOrder(next, accessIds)) {
    return null;
  }
  return next;
}

CollaborationSettings? _collaborationSettings(Map<String, dynamic>? data) {
  if (data == null) {
    return null;
  }
  return CollaborationSettings.fromJson(data);
}

List<UserId> _userIds(Object? value) {
  if (value is! List) {
    return const [];
  }
  return [for (final id in value) id.toString()];
}

bool _sameRoles(
  Map<UserId, CollaborationRole> left,
  Map<UserId, CollaborationRole> right,
) {
  if (left.length != right.length) {
    return false;
  }
  for (final entry in left.entries) {
    if (right[entry.key] != entry.value) {
      return false;
    }
  }
  return true;
}

/// [ids] without repeats, in the order they first appear.
List<UserId> _unique(List<UserId> ids) => ids.toSet().toList();

bool _sameGrants(
  Map<String, List<UserId>> left,
  Map<String, List<UserId>> right,
) {
  if (left.length != right.length) {
    return false;
  }
  for (final entry in left.entries) {
    final other = right[entry.key];
    if (other == null || !_sameMembers(entry.value, other)) {
      return false;
    }
  }
  return true;
}

bool _sameMembers(List<UserId> left, List<UserId> right) {
  return left.toSet().containsAll(right) && right.toSet().containsAll(left);
}

bool _sameOrder(List<UserId> left, List<UserId> right) {
  if (left.length != right.length) {
    return false;
  }
  for (var i = 0; i < left.length; i++) {
    if (left[i] != right[i]) {
      return false;
    }
  }
  return true;
}
