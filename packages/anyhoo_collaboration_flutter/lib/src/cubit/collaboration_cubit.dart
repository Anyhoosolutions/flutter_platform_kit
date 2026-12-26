import 'package:anyhoo_auth/anyhoo_auth.dart';
import 'package:anyhoo_collaboration_flutter/src/cubit/collaboration_state.dart';
import 'package:anyhoo_collaboration_flutter/src/link/invite_link_builder.dart';
import 'package:anyhoo_collaboration_flutter/src/repository/collaborative_document_repository.dart';
import 'package:anyhoo_collaboration_flutter/src/repository/invite_code_repository.dart';
import 'package:anyhoo_collaboration_models/anyhoo_collaboration_models.dart';
import 'package:anyhoo_core/utils/string_utils.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:logging/logging.dart';

final _log = Logger('CollaborationCubit');

enum CollaborationCodeStatus { none, expired, valid, shortlived }

class CollaborationCubit extends Cubit<CollaborationState> {
  CollaborationCubit({
    required this.inviteCodeRepository,
    required this.collaborativeDocumentRepository,
    required this.inviteLinkBuilder,
    this.publicProfiles,
    this.expiryTime = const Duration(hours: 8),
    this.expiryRenewalTime = const Duration(hours: 2),
  }) : super(const CollaborationState(isLoading: true));

  final InviteCodeRepository inviteCodeRepository;
  final CollaborativeDocumentRepository collaborativeDocumentRepository;
  final InviteLinkBuilder inviteLinkBuilder;

  /// With a profile passed to [getLink], used to publish the owner's name so people who join can see it.
  final PublicProfileRepository? publicProfiles;

  /// How long a new or renewed invite code lasts.
  final Duration expiryTime;

  /// A code that expires within this long is renewed when a link is asked for.
  final Duration expiryRenewalTime;

  final Map<(DocumentId, CollaborationRole), InviteCode?> _inviteCodes = {};

  Future<void> loadCollaborationSettings(CollaborativeDocument document) async {
    emit(CollaborationState(isLoading: true, isCollaborated: state.isCollaborated));
    final settings = await collaborativeDocumentRepository.getCollaborationSettings(document.collection, document.id);
    emit(CollaborationState(isCollaborated: settings?.isCollaborative ?? false));
  }

  /// Makes (or reuses) an invite code for [role], turns sharing on and emits a `linkCreated` state that says which
  /// [role] it is for. Asking for a link is asking to share.
  ///
  /// [action] is passed through to the state, for screens that copy the link or show a QR code. [profile] is the
  /// signed-in owner, published so joiners can see their name.
  Future<void> getLink(
    CollaborativeDocument document,
    CollaborationRole role, {
    CollaborationAction? action,
    PublicProfile? profile,
  }) async {
    emit(CollaborationState(isLoading: true, isCollaborated: state.isCollaborated));

    var code = _inviteCodes[(document.id, role)];

    code = switch (_checkCode(code)) {
      CollaborationCodeStatus.none => await _createNewCode(document, role),
      CollaborationCodeStatus.expired => await _createNewCode(document, role),
      CollaborationCodeStatus.shortlived => await _updateCode(code!),
      CollaborationCodeStatus.valid => code,
    };

    _inviteCodes[(document.id, role)] = code;
    // Every time, not only for a new code: a code kept from before sharing was turned off is valid again.
    await collaborativeDocumentRepository.setCollaborative(document.collection, document.id, true);

    final Uri link;
    try {
      link = inviteLinkBuilder.build(code!.code);
    } on StateError catch (e) {
      _log.severe('Could not build invite link', e);
      emit(CollaborationState(errorMessage: e.message, isCollaborated: true));
      return;
    }

    await _publishPublicProfile(profile);

    emit(
      CollaborationState(
        data: CollaborationStateData.linkCreated(link.toString(), action, role: role),
        isCollaborated: true,
      ),
    );
  }

  Future<InviteCode> _createNewCode(CollaborativeDocument document, CollaborationRole role) async {
    final now = DateTime.now();
    final inviteCode = InviteCode(
      code: AnyhooStringUtils.generateRandomString(6),
      expiresAt: now.add(expiryTime),
      createdAt: now,
      updatedAt: now,
      permission: role,
      targetDocId: document.id,
      targetCollection: document.collection,
      previewData: PreviewData(
        title: document.title,
        description: document.description ?? '',
        ownerDisplayName: document.ownerName,
      ),
      createdById: document.ownerId,
      isSingleUse: false,
      usedCount: 0,
    );
    await inviteCodeRepository.createInviteCode(inviteCode);
    return inviteCode;
  }

  Future<InviteCode> _updateCode(InviteCode code) {
    return inviteCodeRepository.updateInviteCode(
      code.copyWith(expiresAt: DateTime.now().add(expiryTime), updatedAt: DateTime.now()),
    );
  }

  CollaborationCodeStatus _checkCode(InviteCode? inviteCode) {
    if (inviteCode == null) {
      return CollaborationCodeStatus.none;
    }
    if (inviteCode.expiresAt.isBefore(DateTime.now())) {
      return CollaborationCodeStatus.expired;
    }
    if (inviteCode.expiresAt.isBefore(DateTime.now().add(expiryRenewalTime))) {
      return CollaborationCodeStatus.shortlived;
    }
    return CollaborationCodeStatus.valid;
  }

  Future<void> _publishPublicProfile(PublicProfile? profile) async {
    final profiles = publicProfiles;
    if (profiles == null || profile == null || profile.id.isEmpty) {
      return;
    }
    try {
      await profiles.save(profile);
    } catch (error, stackTrace) {
      _log.warning('Failed to publish public profile', error, stackTrace);
    }
  }

  /// Turns sharing on, showing the link for [role], or off, which stops every link from working.
  ///
  /// Awaits the change, and on off clears the link and emits `isCollaborated: false`.
  Future<void> setSharing(
    CollaborativeDocument document,
    bool value, {
    required CollaborationRole role,
    CollaborationAction? action,
    PublicProfile? profile,
  }) async {
    if (value) {
      return getLink(document, role, action: action, profile: profile);
    }
    await changeCollaborationStatus(document, false);
  }

  /// Sets whether the document is shared, without making a link. Awaits the change and emits the new
  /// `isCollaborated`. Turning it off also clears the link; turning it on leaves the link to [getLink].
  Future<void> changeCollaborationStatus(CollaborativeDocument document, bool value) async {
    await collaborativeDocumentRepository.setCollaborative(document.collection, document.id, value);
    emit(value ? CollaborationState(data: state.data, isCollaborated: true) : const CollaborationState());
  }
}
