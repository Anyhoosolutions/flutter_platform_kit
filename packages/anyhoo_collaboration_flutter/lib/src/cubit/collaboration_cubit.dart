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
    emit(
      CollaborationState(isLoading: true, isCollaborated: state.isCollaborated),
    );
    final settings = await collaborativeDocumentRepository
        .getCollaborationSettings(document.collection, document.id);
    emit(
      CollaborationState(isCollaborated: settings?.isCollaborative ?? false),
    );
  }

  /// Makes (or reuses) an invite code for [role] and emits a `linkCreated` state.
  /// [profile] is the signed-in owner, published so joiners can see their name.
  Future<void> getLink(
    CollaborativeDocument document,
    CollaborationRole role,
    CollaborationAction action, {
    PublicProfile? profile,
  }) async {
    emit(
      CollaborationState(isLoading: true, isCollaborated: state.isCollaborated),
    );

    var code = _inviteCodes[(document.id, role)];

    code = switch (_checkCode(code)) {
      CollaborationCodeStatus.none => await _createNewCode(document, role),
      CollaborationCodeStatus.expired => await _createNewCode(document, role),
      CollaborationCodeStatus.shortlived => await _updateCode(
        document.collection,
        document.id,
        code!,
      ),
      CollaborationCodeStatus.valid => code,
    };

    _inviteCodes[(document.id, role)] = code;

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
        data: CollaborationStateData.linkCreated(link.toString(), action),
        isCollaborated: true,
      ),
    );
  }

  Future<InviteCode> _createNewCode(
    CollaborativeDocument document,
    CollaborationRole role,
  ) async {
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

    _setItemToCollaborative(document.collection, document.id);
    return inviteCode;
  }

  Future<InviteCode> _updateCode(
    String collection,
    String documentId,
    InviteCode code,
  ) async {
    _setItemToCollaborative(collection, documentId);

    return inviteCodeRepository.updateInviteCode(
      code.copyWith(
        expiresAt: DateTime.now().add(expiryTime),
        updatedAt: DateTime.now(),
      ),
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

  void _setItemToCollaborative(String collection, String documentId) {
    collaborativeDocumentRepository.setCollaborative(
      collection,
      documentId,
      true,
    );
  }

  void changeCollaborationStatus(CollaborativeDocument document, bool value) {
    collaborativeDocumentRepository.setCollaborative(
      document.collection,
      document.id,
      value,
    );
  }
}
