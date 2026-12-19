import 'dart:async';

import 'package:anyhoo_auth/anyhoo_auth.dart';
import 'package:anyhoo_core/anyhoo_core.dart';
import 'package:anyhoo_models/anyhoo_models.dart';
import 'package:anyhoo_remote_config/anyhoo_remote_config.dart';

/// Implemented by an app's repository bundle so the shell can tell it who is signed in.
///
/// The shell calls [bindSignedInUser] each time the auth state changes, before
/// it rebuilds the providers that read from the bundle.
abstract interface class SignedInUserBinder {
  /// [userId] is null when nobody is signed in.
  void bindSignedInUser(String? userId);
}

/// What differs between running with fake data, against the emulators and
/// against real Firebase. Each app implements this once per environment.
///
/// - [U] is the app's user type.
/// - [C] is the app's remote config values.
/// - [R] is the app's repository bundle (its `AppRepositories`).
abstract interface class AppEnvironment<
  U extends AnyhooUser,
  C extends AnyhooRemoteConfigValues<C>,
  R extends SignedInUserBinder
> {
  /// Names the flavor, for example `prod` or `staging`. Error reporting uses it as the environment name.
  String get flavorName;

  /// True for the staging flavor. The shell adds `(Staging)` to the app title.
  bool get isStaging;

  /// Starts Firebase and anything else the other methods depend on.
  /// Called first, before any of the methods below.
  Future<void> initializeInfrastructure(Arguments arguments);

  /// Called after [initializeInfrastructure].
  Future<R> repositories();

  /// Called after [repositories].
  Future<AnyhooAuthCubit<U>> getAuthCubit();

  /// Called after [initializeInfrastructure]. Firebase must already be ready in production.
  Future<RemoteConfigCubit<C>> createRemoteConfigCubit();
}
