import 'dart:async';

import 'package:anyhoo_auth/services/anyhoo_enhance_user_service.dart';
import 'package:anyhoo_auth/models/anyhoo_user_converter.dart';
import 'package:anyhoo_core/anyhoo_core.dart';
import 'package:anyhoo_auth/services/anyhoo_auth_exception.dart';
import 'package:anyhoo_auth/services/anyhoo_auth_service.dart';
import 'package:anyhoo_auth/cubit/anyhoo_auth_state.dart';
import 'package:anyhoo_extension_methods/anyhoo_extension_methods.dart';
import 'package:anyhoo_logging/anyhoo_logging.dart';
import 'package:anyhoo_models/anyhoo_models.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:logging/logging.dart';

/// Cubit for managing authentication state.
///
/// Provides a reactive interface to the [AnyhooAuthService] using BLoC pattern.
///
/// Example:
/// ```dart
/// final authCubit = AuthCubit<MyAppUser>(
///   authService: authService,
///   enhanceUserServices: [
///     AnyhooFirebaseEnhanceUserService(
///       path: 'users',
///       firestore: firebaseInitializer.getFirestore(),
///     ),
///   ],
///   converter: converter,
/// );
///
/// // In your widget
/// BlocProvider(
///   create: (_) => authCubit,
///   child: YourWidget(),
/// )
/// ```
///
final _log = Logger('AnyhooAuthCubit');

class AnyhooAuthCubit<T extends AnyhooUser> extends Cubit<AnyhooAuthState<T>> {
  final AnyhooAuthService authService;
  final AnyhooUserConverter<T> converter;
  final List<AnyhooEnhanceUserService<T>> enhanceUserServices;
  StreamSubscription<Map<String, dynamic>?>? _authStateSubscription;

  AnyhooAuthCubit({required this.authService, required this.converter, this.enhanceUserServices = const []})
      : super(AnyhooAuthState<T>(user: null)) {
    init();
  }

  void init() {
    emit(state.copyWith(user: null, isLoading: true));

    _authStateSubscription = authService.authStateChanges.listen(
      (Map<String, dynamic>? user) async {
        _log.info('Auth state changed (user): $user');
        try {
          if (user == null) {
            emit(state.copyWith(user: null, isLoading: false));
          } else {
            var enhancedUserData = {...user};
            for (final enhanceUserService in enhanceUserServices) {
              enhancedUserData = await enhanceUserService.enhanceUser(enhancedUserData);
              _log.info('Enhanced user data: ${enhancedUserData.toString().substringSafe(0, 55)}...');
            }
            final enhancedUser = safeFromJson(converter.fromJson, enhancedUserData);
            _log.info('Emitting new state with user: ${enhancedUser.toJson().toString().substringSafe(0, 55)}...');
            emit(state.copyWith(user: enhancedUser, isLoading: false));
          }
        } catch (e, stackTrace) {
          _log.severe('Error in auth state stream', e);
          _log.warning('user: ${user?.toString()}');
          SentryHelper.captureException(e, stackTrace: stackTrace, fatal: false);
          emit(state.copyWith(errorMessage: e.toString(), isLoading: false));
        }
      },
      onError: (error, stackTrace) {
        _log.severe('Error in auth state stream', error);
        SentryHelper.captureException(error, stackTrace: stackTrace, fatal: false);
        emit(state.copyWith(errorMessage: error.toString(), isLoading: false));
      },
    );

    final userData = authService.currentUser;
    final user = userData != null ? safeFromJson(converter.fromJson, userData) : null;
    emit(state.copyWith(isLoading: false, user: user));
  }

  @override
  Future<void> close() {
    _authStateSubscription?.cancel();
    return super.close();
  }

  /// Log in with email and password.
  Future<void> login(String email, String password) async {
    _log.info('Logging in with email and password');

    emit(state.copyWith(isLoading: true, errorMessage: null));

    try {
      await authService.loginWithEmailAndPassword(email, password);
    } catch (e, stackTrace) {
      _log.severe('Error logging in with email and password', e);
      _log.info('stackTrace: $stackTrace');
      SentryHelper.captureException(e, stackTrace: stackTrace, fatal: false);
      emit(state.copyWith(
        isLoading: false,
        errorMessage: e.toString(),
      ));
      rethrow;
    }
  }

  /// Create a new account with email and password and sign it in.
  ///
  /// The auth state stream publishes the new user and clears the loading flag.
  /// Rethrows the service error (an [AnyhooAuthException] for the expected
  /// `email-already-in-use`, `weak-password` and `invalid-email` cases).
  Future<void> createUserWithEmailAndPassword(String email, String password) async {
    _log.info('Creating a user with email and password');

    emit(state.copyWith(isLoading: true, errorMessage: null));

    try {
      await authService.createUserWithEmailAndPassword(email, password);
    } catch (e, stackTrace) {
      _log.severe('Error creating a user with email and password', e);
      if (!(e is AnyhooAuthException && _expectedCreateCodes.contains(e.code))) {
        SentryHelper.captureException(e, stackTrace: stackTrace, fatal: false);
      }
      emit(state.copyWith(
        isLoading: false,
        errorMessage: e.toString(),
      ));
      rethrow;
    }
  }

  static const _expectedCreateCodes = {
    AnyhooAuthException.emailAlreadyInUse,
    'weak-password',
    'invalid-email',
  };

  /// Send a password reset email. Rethrows the service error (an
  /// [AnyhooAuthException] with `invalid-email` for a malformed address).
  Future<void> sendPasswordResetEmail(String email) async {
    _log.info('Sending password reset email');
    emit(state.copyWith(isLoading: true, errorMessage: null));
    try {
      await authService.sendPasswordResetEmail(email);
      emit(state.copyWith(isLoading: false, errorMessage: null));
    } catch (e, stackTrace) {
      _log.severe('Error sending password reset email', e);
      if (!(e is AnyhooAuthException && e.code == 'invalid-email')) {
        SentryHelper.captureException(e, stackTrace: stackTrace, fatal: false);
      }
      emit(state.copyWith(isLoading: false, errorMessage: e.toString()));
      rethrow;
    }
  }

  /// Log in with Google.
  Future<void> loginWithGoogle() async {
    _log.info('Logging in with Google');

    emit(state.copyWith(isLoading: true, errorMessage: null));

    try {
      await authService.loginWithGoogle();
    } catch (e, stackTrace) {
      _log.severe('Error logging in with Google', e);
      SentryHelper.captureException(e, stackTrace: stackTrace, fatal: false);
      emit(state.copyWith(
        isLoading: false,
        errorMessage: e.toString(),
      ));
      rethrow;
    }
  }

  /// Log in with Apple.
  Future<void> loginWithApple() async {
    _log.info('Logging in with Apple');

    emit(state.copyWith(isLoading: true, errorMessage: null));

    try {
      await authService.loginWithApple();
    } catch (e, stackTrace) {
      _log.severe('Error logging in with Apple', e);
      SentryHelper.captureException(e, stackTrace: stackTrace, fatal: false);
      emit(state.copyWith(
        isLoading: false,
        errorMessage: e.toString(),
      ));
      rethrow;
    }
  }

  /// Log in with anonymous.
  Future<void> loginWithAnonymous() async {
    _log.info('Logging in with anonymous');

    emit(state.copyWith(isLoading: true, errorMessage: null));

    try {
      await authService.loginWithAnonymous();
    } catch (e, stackTrace) {
      _log.severe('Error logging in with anonymous', e);
      SentryHelper.captureException(e, stackTrace: stackTrace, fatal: false);
      emit(state.copyWith(
        isLoading: false,
        errorMessage: e.toString(),
      ));
      rethrow;
    }
  }

  /// Upgrade the signed-in guest by linking a Google account. Keeps the uid.
  Future<void> linkWithGoogle() => _link('Google', authService.linkWithGoogle);

  /// Upgrade the signed-in guest by linking an Apple account. Keeps the uid.
  Future<void> linkWithApple() => _link('Apple', authService.linkWithApple);

  /// Upgrade the signed-in guest by linking an email and password. Keeps the uid.
  Future<void> linkWithEmailAndPassword(String email, String password) =>
      _link('email', () => authService.linkWithEmailAndPassword(email, password));

  Future<void> _link(String provider, Future<void> Function() link) async {
    _log.info('Linking $provider to the current user');
    emit(state.copyWith(isLoading: true, errorMessage: null));
    try {
      await link();
      // The auth stream publishes the upgraded user; clear the spinner in case
      // it does not fire for a link.
      emit(state.copyWith(isLoading: false, errorMessage: null));
    } catch (e, stackTrace) {
      _log.severe('Error linking $provider', e);
      // An already-used credential is an expected outcome the app handles.
      if (!(e is AnyhooAuthException && _expectedLinkCodes.contains(e.code))) {
        SentryHelper.captureException(e, stackTrace: stackTrace, fatal: false);
      }
      emit(state.copyWith(isLoading: false, errorMessage: e.toString()));
      rethrow;
    }
  }

  static const _expectedLinkCodes = {
    AnyhooAuthException.credentialAlreadyInUse,
    AnyhooAuthException.emailAlreadyInUse,
  };

  /// Log out the current user.
  Future<void> logout() async {
    _log.info('Logging out');
    emit(state.copyWith(isLoading: true, errorMessage: null));

    try {
      await authService.logout();
      // Don't manually emit user: null here - let the authStateChanges stream handle it
      // The stream listener will emit the updated state with user: null and isLoading: false
    } catch (e, stackTrace) {
      _log.severe('Error logging out', e);
      SentryHelper.captureException(e, stackTrace: stackTrace, fatal: false);
      emit(state.copyWith(
        isLoading: false,
        errorMessage: e.toString(),
      ));
      rethrow;
    }
  }

  Future<void> saveUser(T user) async {
    _log.info('Saving user');
    emit(state.copyWith(isLoading: true, errorMessage: null));

    try {
      var enhancedUserData = copyAnyhooUser(user);
      for (final enhanceUserService in enhanceUserServices) {
        enhancedUserData = await enhanceUserService.saveUser(enhancedUserData);
      }
      emit(state.copyWith(isLoading: false, errorMessage: null, user: enhancedUserData));
    } catch (e, stackTrace) {
      _log.severe('Error saving user', e);
      SentryHelper.captureException(e, stackTrace: stackTrace, fatal: false);
      emit(state.copyWith(isLoading: false, errorMessage: e.toString()));
      rethrow;
    }
  }

  Future<void> refreshUser(T user) async {
    emit(state.copyWith(user: null, isLoading: true));

    var enhancedUserData = {...user.toJson()};
    for (final enhanceUserService in enhanceUserServices) {
      enhancedUserData = await enhanceUserService.enhanceUser(enhancedUserData);
    }

    final updatedUser = safeFromJson((json) => converter.fromJson(json), enhancedUserData);
    emit(state.copyWith(user: updatedUser, isLoading: false));
  }

  Future<void> updateDisplayName(String displayName) async {
    _log.info('Updating display name');
    emit(state.copyWith(isLoading: true, errorMessage: null));
    try {
      await authService.updateDisplayName(displayName);
      emit(state.copyWith(isLoading: false, errorMessage: null));
    } catch (e, stackTrace) {
      _log.severe('Error updating display name', e);
      SentryHelper.captureException(e, stackTrace: stackTrace, fatal: false);
      emit(state.copyWith(isLoading: false, errorMessage: e.toString()));
      rethrow;
    }
  }

  Future<void> sendEmailVerification() async {
    _log.info('Sending email verification');
    emit(state.copyWith(isLoading: true, errorMessage: null));
    try {
      await authService.sendEmailVerification();
      emit(state.copyWith(isLoading: false, errorMessage: null));
    } catch (e, stackTrace) {
      _log.severe('Error sending email verification', e);
      SentryHelper.captureException(e, stackTrace: stackTrace, fatal: false);
      emit(state.copyWith(isLoading: false, errorMessage: e.toString()));
      rethrow;
    }
  }

  Future<void> updatePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    _log.info('Updating password');
    emit(state.copyWith(isLoading: true, errorMessage: null));
    try {
      await authService.updatePassword(currentPassword: currentPassword, newPassword: newPassword);
    } catch (e, stackTrace) {
      _log.severe('Error updating password', e);
      SentryHelper.captureException(e, stackTrace: stackTrace, fatal: false);
      emit(state.copyWith(isLoading: false, errorMessage: e.toString()));
      rethrow;
    }
    emit(state.copyWith(isLoading: false, errorMessage: null));
  }

  Future<void> deleteAccount({String? currentPassword}) async {
    _log.info('Deleting account');
    emit(state.copyWith(isLoading: true, errorMessage: null));
    try {
      await authService.deleteAccount(currentPassword: currentPassword);
      emit(state.copyWith(isLoading: false, errorMessage: null));
    } catch (e, stackTrace) {
      _log.severe('Error deleting account', e);
      SentryHelper.captureException(e, stackTrace: stackTrace, fatal: false);
      emit(state.copyWith(isLoading: false, errorMessage: e.toString()));
      rethrow;
    }
  }

  T copyAnyhooUser(T user) {
    return safeFromJson((json) => converter.fromJson(json), user.toJson());
  }

  @override
  void onChange(Change<AnyhooAuthState<T>> change) {
    super.onChange(change);
    _log.info('Auth state changed: ${change.toString().substringSafe(0, 60)}...');
  }
}
