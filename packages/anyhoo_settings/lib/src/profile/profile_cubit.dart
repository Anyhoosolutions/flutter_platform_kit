import 'package:anyhoo_auth/anyhoo_auth.dart';
import 'package:anyhoo_models/anyhoo_models.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:logging/logging.dart';

import 'profile_state.dart';
import 'profile_user_adapter.dart';

final _log = Logger('ProfileCubit');

class ProfileCubit<T extends AnyhooUser> extends Cubit<ProfileState> {
  ProfileCubit({
    required this._publicProfiles,
    required this._authCubit,
    required this._adapter,
  }) : super(const ProfileState());

  final PublicProfileCubit _publicProfiles;
  final AnyhooAuthCubit<T> _authCubit;
  final ProfileUserAdapter<T> _adapter;

  Future<void> load() async {
    emit(state.copyWith(isLoading: true, error: null, notice: null));
    final user = _authCubit.state.user;
    if (user == null || user.id.isEmpty) {
      emit(state.copyWith(isLoading: false, error: ProfileError.noUser));
      return;
    }
    try {
      await _publicProfiles.load();
      emit(_stateFrom(user, _publicProfiles.state.profile).copyWith(isLoading: false));
    } catch (error, stackTrace) {
      _log.warning('Failed to load profile', error, stackTrace);
      emit(state.copyWith(isLoading: false, error: ProfileError.generic));
    }
  }

  Future<void> saveDisplayName(String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) {
      return;
    }
    final user = _authCubit.state.user;
    if (user == null || user.id.isEmpty) {
      emit(state.copyWith(error: ProfileError.noUser));
      return;
    }

    emit(state.copyWith(isSaving: true, error: null, notice: null));
    try {
      await _authCubit.updateDisplayName(trimmed);
      await _authCubit.saveUser(_adapter.withName(user, trimmed));
      await _publicProfiles.updateIfPublished(displayName: trimmed, photoUrl: state.photoUrl);
      emit(state.copyWith(isSaving: false, displayName: trimmed, notice: ProfileNotice.nameSaved));
    } catch (error, stackTrace) {
      _log.warning('Failed to save display name', error, stackTrace);
      emit(state.copyWith(isSaving: false, error: _errorOf(error)));
    }
  }

  Future<void> sendEmailVerification() async {
    emit(state.copyWith(isSaving: true, error: null, notice: null));
    try {
      await _authCubit.sendEmailVerification();
      emit(state.copyWith(isSaving: false, notice: ProfileNotice.verificationSent));
    } catch (error, stackTrace) {
      _log.warning('Failed to send verification email', error, stackTrace);
      emit(state.copyWith(isSaving: false, error: _errorOf(error)));
    }
  }

  Future<void> updatePassword({required String currentPassword, required String newPassword}) async {
    emit(state.copyWith(isSaving: true, error: null, notice: null));
    try {
      await _authCubit.updatePassword(currentPassword: currentPassword, newPassword: newPassword);
      emit(state.copyWith(isSaving: false, notice: ProfileNotice.passwordChanged));
    } catch (error, stackTrace) {
      _log.warning('Failed to update password', error, stackTrace);
      emit(state.copyWith(isSaving: false, error: _errorOf(error)));
    }
  }

  /// Clears a published name and photo, then deletes the Firebase Auth user.
  ///
  /// Rules disallow deleting `publicProfiles/{id}`, so an existing document stays
  /// with empty fields. If deletion fails, the previous public profile is restored.
  Future<void> deleteAccount({String? currentPassword}) async {
    final user = _authCubit.state.user;
    if (user == null || user.id.isEmpty) {
      emit(state.copyWith(error: ProfileError.noUser));
      return;
    }

    final previous = _publicProfiles.state.profile;
    emit(state.copyWith(isSaving: true, error: null, notice: null));
    try {
      await _publicProfiles.updateIfPublished(displayName: '', photoUrl: '');
      await _authCubit.deleteAccount(currentPassword: currentPassword);
      emit(state.copyWith(isSaving: false, displayName: '', photoUrl: ''));
    } catch (error, stackTrace) {
      _log.warning('Failed to delete account', error, stackTrace);
      if (previous != null) {
        try {
          await _publicProfiles.publish(displayName: previous.displayName, photoUrl: previous.photoUrl);
        } catch (restoreError, restoreStack) {
          _log.warning('Failed to restore public profile after delete error', restoreError, restoreStack);
        }
      }
      emit(state.copyWith(isSaving: false, error: _errorOf(error)));
    }
  }

  ProfileState _stateFrom(T user, PublicProfile? profile) {
    final identity = _adapter.identityOf(user);
    final storedName = profile?.displayName ?? '';
    final storedPhoto = profile?.photoUrl ?? '';
    return ProfileState(
      displayName: storedName.isNotEmpty ? storedName : identity.name,
      photoUrl: storedPhoto.isNotEmpty ? storedPhoto : identity.photoUrl,
      email: identity.email,
      emailVerified: identity.emailVerified,
      isPrivateRelay: identity.email.toLowerCase().endsWith('@privaterelay.appleid.com'),
      isAnonymous: identity.isAnonymous,
      hasPasswordProvider: identity.providerIds.contains('password'),
      providerIds: identity.providerIds,
    );
  }

  ProfileError _errorOf(Object error) {
    if (error is AnyhooAuthException) {
      return switch (error.code) {
        'wrong-password' => ProfileError.wrongPassword,
        'weak-password' => ProfileError.weakPassword,
        'requires-recent-login' => ProfileError.recentLoginRequired,
        'no-user' => ProfileError.noUser,
        _ => ProfileError.generic,
      };
    }
    return ProfileError.generic;
  }
}
