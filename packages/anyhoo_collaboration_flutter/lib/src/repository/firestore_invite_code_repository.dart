import 'package:anyhoo_collaboration_flutter/src/repository/invite_code_repository.dart';
import 'package:anyhoo_collaboration_models/anyhoo_collaboration_models.dart';
import 'package:anyhoo_firebase/anyhoo_firebase.dart';
import 'package:logging/logging.dart';

final _log = Logger('FirestoreInviteCodeRepository');

class FirestoreInviteCodeRepository implements InviteCodeRepository {
  FirestoreInviteCodeRepository({required this._firestoreService});

  final FirestoreService _firestoreService;

  @override
  Future<InviteCode?> getInviteCode(String code) async {
    final codeDoc = await _firestoreService.getDocument('inviteCodes/$code');
    return codeDoc != null ? InviteCode.fromJson(codeDoc) : null;
  }

  @override
  Future<InviteCode?> createInviteCode(InviteCode inviteCode) async {
    _log.info(
      'createInviteCode: ${inviteCode.code} for ${inviteCode.targetCollection}/${inviteCode.targetDocId}',
    );
    final code = await _firestoreService.addDocument(
      path: 'inviteCodes',
      data: inviteCode.toJson(),
      docId: inviteCode.code,
    );
    return inviteCode.copyWith(code: code);
  }

  @override
  Future<InviteCode> updateInviteCode(InviteCode inviteCode) async {
    final updated = inviteCode.copyWith(updatedAt: DateTime.now().toUtc());
    await _firestoreService.updateDocument(
      'inviteCodes',
      inviteCode.code,
      updated.toJson(),
    );
    return updated;
  }

  @override
  Future<void> deleteInviteCode(String code) async {
    await _firestoreService.deleteDocument('inviteCodes/', code);
  }

  @override
  Future<void> acceptInvite(
    InviteCode inviteCode,
    InviteAcceptance accept,
  ) async {
    const path = 'inviteAcceptances';
    final docId = '${inviteCode.code}-${accept.userId.trim()}';

    // The id is the code plus the user, and the rules only allow a create. An
    // earlier try the server never finished would block this one, so clear it.
    // A finished acceptance has an item and is left alone.
    final earlier = await _firestoreService.getDocument('$path/$docId');
    if (earlier != null && earlier['itemId'] == null) {
      await _firestoreService.deleteDocument(path, docId);
    }

    await _firestoreService.addDocument(
      path: path,
      data: accept.toJson(),
      docId: docId,
      idFields: {'id': ''},
    );
  }

  @override
  Future<InviteAcceptance?> getInviteAccept(
    InviteCode inviteCode,
    UserId userId,
  ) async {
    final docId = '${inviteCode.code}-${userId.trim()}';
    final acceptDoc = await _firestoreService.getDocument(
      'inviteAcceptances/$docId',
    );
    return acceptDoc != null ? InviteAcceptance.fromJson(acceptDoc) : null;
  }
}
