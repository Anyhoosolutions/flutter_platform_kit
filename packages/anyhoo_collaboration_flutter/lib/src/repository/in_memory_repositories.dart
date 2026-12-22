import 'package:anyhoo_collaboration_flutter/src/repository/collaborative_document_repository.dart';
import 'package:anyhoo_collaboration_flutter/src/repository/invite_code_repository.dart';
import 'package:anyhoo_collaboration_models/anyhoo_collaboration_models.dart';

/// For fake environments, widgetbook and tests.
class InMemoryInviteCodeRepository implements InviteCodeRepository {
  InMemoryInviteCodeRepository({
    Map<String, InviteCode>? inviteCodes,
    this.onAccept,
  }) : inviteCodes = inviteCodes ?? {};

  final Map<String, InviteCode> inviteCodes;

  /// Called when someone accepts, so a fake app can give the user access like the Cloud Function does.
  final void Function(InviteCode inviteCode, InviteAcceptance accept)? onAccept;

  final _acceptances = <String, InviteAcceptance>{};

  @override
  Future<InviteCode?> getInviteCode(String code) async => inviteCodes[code];

  @override
  Future<InviteCode?> createInviteCode(InviteCode inviteCode) async {
    inviteCodes[inviteCode.code] = inviteCode;
    return inviteCode;
  }

  @override
  Future<InviteCode> updateInviteCode(InviteCode inviteCode) async {
    inviteCodes[inviteCode.code] = inviteCode;
    return inviteCode;
  }

  @override
  Future<void> deleteInviteCode(String id) async {
    inviteCodes.remove(id);
  }

  @override
  Future<void> acceptInvite(
    InviteCode inviteCode,
    InviteAcceptance accept,
  ) async {
    onAccept?.call(inviteCode, accept);
    // Completes at once, as the Cloud Function does.
    _acceptances['${inviteCode.code}:${accept.userId}'] = accept.copyWith(
      status: InviteAcceptanceStatus.completed,
      collectionType: inviteCode.targetCollection,
      itemId: inviteCode.targetDocId,
    );
  }

  @override
  Future<InviteAcceptance?> getInviteAccept(
    InviteCode inviteCode,
    UserId userId,
  ) async => _acceptances['${inviteCode.code}:$userId'];
}

class InMemoryCollaborativeDocumentRepository
    implements CollaborativeDocumentRepository {
  InMemoryCollaborativeDocumentRepository({
    Map<String, CollaborationSettings>? settings,
  }) : settings = settings ?? {};

  /// By `collection/documentId`.
  final Map<String, CollaborationSettings> settings;

  @override
  Future<CollaborationSettings?> getCollaborationSettings(
    String collection,
    String documentId,
  ) async => settings['$collection/$documentId'];

  @override
  Future<void> setCollaborative(
    String collection,
    String documentId,
    bool isCollaborative,
  ) async {
    final key = '$collection/$documentId';
    final current =
        settings[key] ??
        const CollaborationSettings(isCollaborative: false, roles: {});
    settings[key] = current.copyWith(isCollaborative: isCollaborative);
  }
}
