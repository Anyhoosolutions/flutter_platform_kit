import 'package:anyhoo_collaboration_functions/src/document_store.dart';
import 'package:anyhoo_collaboration_models/anyhoo_collaboration_models.dart';
import 'package:shelf/shelf.dart';

/// Handles an invite that targets something other than a collaborative document,
/// such as joining a club. Return a failing [Response] to refuse the invite, or
/// null when the user was added. The service then marks the invite used and the
/// acceptance completed.
typedef CustomInviteHandler =
    Future<Response?> Function(InviteCode invite, UserId userId);

/// Runs when a document is created in `inviteAcceptances`. Checks the invite and
/// the document, gives the user access, and completes the acceptance.
class AcceptInviteService {
  AcceptInviteService({required this.store, this.customHandlers = const {}});

  final DocumentStore store;

  /// By `targetCollection`. An invite whose target collection has a handler here
  /// skips the collaborative-document checks and is handled by the handler.
  final Map<String, CustomInviteHandler> customHandlers;

  /// 200 means the user now has access; any other status says why not.
  Future<Response> handleAcceptInvite(InviteAcceptance acceptance) async {
    final acceptanceId = acceptance.id;
    if (acceptanceId == null) {
      return Response.badRequest(body: 'The acceptance has no id');
    }

    final InviteCode invite;
    try {
      invite = await getInviteCodeDoc(acceptance.code);
    } catch (_) {
      return Response.badRequest(body: 'Invite code does not exist');
    }

    final inviteFailure = _checkInviteCode(invite);
    if (inviteFailure != null) {
      return inviteFailure;
    }

    final userId = acceptance.userId;
    final custom = customHandlers[invite.targetCollection];
    if (custom != null) {
      final failure = await custom(invite, userId);
      if (failure != null) {
        return failure;
      }
    } else {
      final failure = await _checkDocument(invite, userId);
      if (failure != null) {
        return failure;
      }
      await _addUserToDocument(invite, userId);
    }

    await _completeAcceptance(invite, acceptanceId);
    return Response.ok('OK');
  }

  Response? _checkInviteCode(InviteCode invite) {
    if (invite.expiresAt.isBefore(DateTime.now())) {
      return Response.badRequest(body: 'Invite code has expired');
    }
    return null;
  }

  Future<Response?> _checkDocument(InviteCode invite, UserId userId) async {
    final document = await getDocument(
      invite.targetCollection,
      invite.targetDocId,
    );
    final settings = await getCollaborationSettings(
      invite.targetCollection,
      invite.targetDocId,
    );

    if (document.ownerId != invite.createdById) {
      return Response.badRequest(
        body:
            'The owner of the document was not the one who created the invite code',
      );
    }
    if (settings == null || !settings.isCollaborative) {
      return Response.badRequest(body: 'The document is not shared');
    }
    if (settings.blockedUserIds.contains(userId)) {
      return Response.badRequest(
        body: 'User is blocked from accessing this document',
      );
    }
    if (document.accessIds.contains(userId) &&
        settings.roles.containsKey(userId)) {
      return Response.badRequest(
        body: 'User already has access to this document',
      );
    }
    return null;
  }

  Future<void> _addUserToDocument(InviteCode invite, UserId userId) async {
    final collection = invite.targetCollection;
    final documentId = invite.targetDocId;
    final document = await getDocument(collection, documentId);
    final settings =
        await getCollaborationSettings(collection, documentId) ??
        const CollaborationSettings(isCollaborative: false, roles: {});

    final accessIds = [...document.accessIds];
    if (!accessIds.contains(userId)) {
      accessIds.add(userId);
    }
    final updatedSettings = settings.copyWith(
      roles: {...settings.roles, userId: invite.permission},
    );

    await store.updateDocument('$collection/$documentId', {
      'accessIds': accessIds,
    });
    await store.updateDocument(
      collaborationSettingsPath(collection, documentId),
      updatedSettings.toJson(),
    );
  }

  Future<void> _completeAcceptance(
    InviteCode invite,
    String acceptanceId,
  ) async {
    await store.updateDocument('inviteCodes/${invite.code}', {
      'usedCount': invite.usedCount + 1,
    });
    await store.updateDocument('inviteAcceptances/$acceptanceId', {
      'status': InviteAcceptanceStatus.completed.name,
      'collectionType': invite.targetCollection,
      'itemId': invite.targetDocId,
    });
  }

  Future<InviteCode> getInviteCodeDoc(String code) =>
      store.getDocument('inviteCodes/$code', InviteCode.fromJson);

  Future<CollaborativeDocument> getDocument(String collection, String id) =>
      // The collection and id come from the path. Apps do not have to store them in the document.
      store.getDocument(
        '$collection/$id',
        (json) => CollaborativeDocumentImpl.fromJson({
          ...json,
          'collection': collection,
          'id': id,
        }),
      );

  Future<CollaborationSettings?> getCollaborationSettings(
    String collection,
    String id,
  ) async {
    final data = await store.getData(collaborationSettingsPath(collection, id));
    return data == null ? null : CollaborationSettings.fromJson(data);
  }
}
