import 'package:freezed_annotation/freezed_annotation.dart';

part 'profile_state.freezed.dart';

enum ProfileNotice { nameSaved, verificationSent, passwordChanged }

enum ProfileError { generic, wrongPassword, weakPassword, recentLoginRequired, noUser }

@freezed
abstract class ProfileState with _$ProfileState {
  const ProfileState._();

  const factory ProfileState({
    @Default(true) bool isLoading,
    @Default(false) bool isSaving,
    @Default('') String displayName,
    @Default('') String photoUrl,
    @Default('') String email,
    @Default(false) bool emailVerified,
    @Default(false) bool isPrivateRelay,
    @Default(false) bool isAnonymous,
    @Default(false) bool hasPasswordProvider,
    @Default(<String>[]) List<String> providerIds,
    ProfileNotice? notice,
    ProfileError? error,
  }) = _ProfileState;

  bool get hasEmail => email.trim().isNotEmpty;
}
