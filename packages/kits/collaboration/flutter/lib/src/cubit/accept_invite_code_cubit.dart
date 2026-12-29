import 'package:anyhoo_auth/anyhoo_auth.dart';
import 'package:anyhoo_collaboration_flutter/src/cubit/accept_invite_code_state.dart';
import 'package:anyhoo_collaboration_flutter/src/repository/invite_code_repository.dart';
import 'package:anyhoo_collaboration_models/anyhoo_collaboration_models.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:logging/logging.dart';

final _log = Logger('AcceptInviteCodeCubit');

class AcceptInviteCodeCubit extends Cubit<AcceptInviteCodeState> {
  AcceptInviteCodeCubit({
    required this.inviteCodeRepository,
    required this.currentUserId,
    this.publicProfiles,
    this.currentProfile,
    this.acceptTimeout = defaultAcceptTimeout,
  }) : super(AcceptInviteCodeState(data: AcceptInviteCodeStateData.initial()));

  final InviteCodeRepository inviteCodeRepository;
  final String currentUserId;

  /// With [currentProfile], used to publish the name of whoever joins, so the owner
  /// can see who they are, such as when saying who brings which dish.
  final PublicProfileRepository? publicProfiles;
  final PublicProfile? currentProfile;

  /// How long to wait for the Cloud Function to complete the acceptance.
  /// How long to wait for the Cloud Function before giving up. A cold start is two functions in a row (the Firestore
  /// trigger, then the Dart function that completes the acceptance), which can take several seconds the first time.
  static const defaultAcceptTimeout = Duration(seconds: 15);

  /// How long to wait for the function to complete the acceptance.
  final Duration acceptTimeout;

  Future<void> getCode(String code) async {
    emit(const AcceptInviteCodeState(isLoading: true));
    try {
      final inviteCode = await inviteCodeRepository.getInviteCode(code);
      emit(AcceptInviteCodeState(data: AcceptInviteCodeStateData.loadedInviteCode(inviteCode!)));
    } catch (e) {
      emit(AcceptInviteCodeState(errorMessage: 'Error getting invite code\n$e'));
    }
  }

  Future<void> _publishProfile() async {
    final profiles = publicProfiles;
    final profile = currentProfile;
    if (profiles == null || profile == null || profile.id.isEmpty) return;
    try {
      await profiles.save(profile);
    } catch (error) {
      // Joining still works; the owner just sees no name.
      _log.warning('Could not publish the public profile: $error');
    }
  }

  Future<void> acceptInvite(InviteCode inviteCode) async {
    emit(AcceptInviteCodeState(data: AcceptInviteCodeStateData.waitingForAccept()));

    await _publishProfile();

    try {
      final accept = InviteAcceptance(
        id: null,
        code: inviteCode.code,
        userId: currentUserId,
        status: InviteAcceptanceStatus.pending,
        errorMessage: null,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
      await inviteCodeRepository.acceptInvite(inviteCode, accept);
    } catch (e) {
      _log.severe("error accepting invite, couldn't write to database: $e");
      emit(const AcceptInviteCodeState(errorMessage: "Error accepting invite, couldn't write to database"));
      return;
    }
    _log.fine('wrote acceptInvite: $inviteCode');

    // Wait for the Cloud Function to complete the acceptance. Once it has, the
    // user has access and can be sent to the item.
    final started = DateTime.now();
    InviteAcceptance? accept;
    while (DateTime.now().difference(started) < acceptTimeout) {
      accept = await inviteCodeRepository.getInviteAccept(inviteCode, currentUserId);
      if (accept != null && accept.collectionType != null && accept.itemId != null) {
        break;
      }
      await Future.delayed(const Duration(milliseconds: 100));
    }

    if (accept == null || accept.collectionType == null || accept.itemId == null) {
      emit(
        AcceptInviteCodeState(
          errorMessage:
              "Error accepting invite, couldn't read updated data from database. "
              'accept.collectionType = ${accept?.collectionType}, accept.itemId = ${accept?.itemId}',
        ),
      );
      return;
    }

    emit(AcceptInviteCodeState(data: AcceptInviteCodeStateData.inviteAccepted(accept, role: inviteCode.permission)));
  }
}
