import 'package:anyhoo_auth/anyhoo_auth.dart';
import 'package:anyhoo_models/anyhoo_models.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:logging/logging.dart';

final _log = Logger('OnboardingCubit');

class OnboardingState extends Equatable {
  const OnboardingState({this.isSaving = false, this.hasError = false});

  final bool isSaving;
  final bool hasError;

  OnboardingState copyWith({bool? isSaving, bool? hasError}) {
    return OnboardingState(isSaving: isSaving ?? this.isSaving, hasError: hasError ?? this.hasError);
  }

  @override
  List<Object?> get props => [isSaving, hasError];
}

/// Saves what an `OnboardingFlow` collected.
///
/// [applyValues] gets the signed-in user and the collected values and returns the user to save. It sets the
/// app's own "onboarding done" flag too, because the user type is the app's. The auth cubit then emits the saved
/// user, which is what makes the app's router guard leave the onboarding page.
///
/// ```dart
/// OnboardingCubit<User>(
///   authCubit: authCubit,
///   applyValues: (user, values) async => user.copyWith(
///     name: (values['name'] as String).trim(),
///     onboardingCompleted: true,
///   ),
/// )
/// ```
class OnboardingCubit<U extends AnyhooUser> extends Cubit<OnboardingState> {
  OnboardingCubit({required this._authCubit, required this.applyValues}) : super(const OnboardingState());

  final AnyhooAuthCubit<U> _authCubit;
  final Future<U> Function(U user, Map<String, Object?> values) applyValues;

  /// Applies [values] and saves the user. Returns false if it could not (so it fits `OnboardingFlow.onFinish`).
  /// Does nothing while a save is running or when nobody is signed in.
  Future<bool> complete(Map<String, Object?> values) async {
    final user = _authCubit.state.user;
    if (user == null || state.isSaving) return false;

    emit(state.copyWith(isSaving: true, hasError: false));
    try {
      await _authCubit.saveUser(await applyValues(user, values));
      emit(state.copyWith(isSaving: false));
      return true;
    } catch (error, stackTrace) {
      _log.warning('Failed to complete onboarding', error, stackTrace);
      emit(state.copyWith(isSaving: false, hasError: true));
      return false;
    }
  }
}
