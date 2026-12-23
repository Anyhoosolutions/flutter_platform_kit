import 'package:anyhoo_auth/anyhoo_auth.dart';
import 'package:anyhoo_models/anyhoo_models.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// The providers an app adds to the widget tree. Part of `AppShellSpec`.
class const ProvidersInfo<AppUser extends AnyhooUser, AppRepositories>({
  /// Repository providers for the app's repositories. They are rebuilt for each
  /// signed-in user, so anything cached in them is dropped on sign-out.
  /// The shell itself provides the repository bundle and `Arguments`.
  final List<RepositoryProvider<dynamic>> Function(
    AppRepositories repositories,
  )?
  repositories,

  /// Bloc providers for app-wide cubits, below [repositories] so they can read repositories.
  /// The shell itself provides the auth, logging, remote config and theme settings cubits.
  final List<BlocProvider<dynamic>> Function(
    AnyhooAuthCubit<AppUser> authCubit,
  )?
  blocs,
});
