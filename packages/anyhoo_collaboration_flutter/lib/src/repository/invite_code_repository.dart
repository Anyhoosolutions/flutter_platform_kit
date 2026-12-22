import 'package:anyhoo_collaboration_models/anyhoo_collaboration_models.dart';

abstract class InviteCodeRepository {
  Future<InviteCode?> getInviteCode(String code);

  Future<InviteCode?> createInviteCode(InviteCode inviteCode);

  Future<InviteCode> updateInviteCode(InviteCode inviteCode);

  Future<void> deleteInviteCode(String id);

  /// Writes a pending [InviteAcceptance]. A Cloud Function completes it.
  Future<void> acceptInvite(InviteCode inviteCode, InviteAcceptance accept);

  Future<InviteAcceptance?> getInviteAccept(
    InviteCode inviteCode,
    UserId userId,
  );
}
