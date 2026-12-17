import 'package:anyhoo_collaboration_models/anyhoo_collaboration_models.dart';
import 'package:equatable/equatable.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'accept_invite_code_state.freezed.dart';

class AcceptInviteCodeState extends Equatable {
  const AcceptInviteCodeState({
    this.data,
    this.errorMessage,
    this.isLoading = false,
  });

  final AcceptInviteCodeStateData? data;
  final String? errorMessage;
  final bool isLoading;

  @override
  List<Object?> get props => [data, errorMessage, isLoading];
}

@freezed
sealed class AcceptInviteCodeStateData with _$AcceptInviteCodeStateData {
  factory AcceptInviteCodeStateData.initial() =
      AcceptInviteCodeInitialStateData;
  factory AcceptInviteCodeStateData.loading() =
      AcceptInviteCodeLoadingStateData;
  factory AcceptInviteCodeStateData.waitingForAccept() =
      AcceptInviteCodeWaitingForAcceptStateData;
  factory AcceptInviteCodeStateData.loadedInviteCode(InviteCode inviteCode) =
      AcceptInviteCodeLoadedInviteCodeStateData;
  factory AcceptInviteCodeStateData.inviteAccepted(
    InviteAcceptance inviteAcceptance,
  ) = AcceptInviteCodeInviteAcceptedStateData;
}
