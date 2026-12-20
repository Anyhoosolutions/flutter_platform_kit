import 'dart:async';

import 'package:anyhoo_app_shell/src/app_environment.dart';
import 'package:anyhoo_auth/anyhoo_auth.dart';
import 'package:anyhoo_logging/anyhoo_logging.dart';
import 'package:anyhoo_models/anyhoo_models.dart';
import 'package:anyhoo_remote_config/anyhoo_remote_config.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Everything an app decides about its own shell. Passed to `bootstrapApp`.
///
/// The router is not described here, it is created by the app: [routerBuilder]
/// returns the app's own router config, with its routes, codec and auth guard.
/// The shell never names a route type.
///
/// Type parameters, which an app can hide behind a `typedef`:
/// - [AppUser] the app's user type
/// - [AppRemoteConfigValues] the app's remote config values
/// - [AppRepositories] the app's repository bundle
/// - [ThemeVariant] the app's enum of themes
/// - [AppRouterConfig] the app's router config type
class AppShellSpec<
  AppUser extends AnyhooUser,
  AppRemoteConfigValues extends AnyhooRemoteConfigValues<AppRemoteConfigValues>,
  AppRepositories extends SignedInUserBinder,
  ThemeVariant extends Enum,
  AppRouterConfig extends RouterConfig<Object>
> {
  const AppShellSpec({
    required this.title,
    required this.themeVariants,
    required this.fallbackThemeVariant,
    required this.lightTheme,
    required this.darkTheme,
    required this.routerBuilder,
    required this.userIdOf,
    required this.loggingCubit,
    required this.loggingConfiguration,
    this.repositoryProviders,
    this.blocProviders,
    this.wrapApp,
    this.initLocale,
    this.wrapRoot,
    this.localeOf,
    this.runWithErrorReporting,
    this.onServicesReady,
  });

  /// The app title. `(Staging)` is added in the staging flavor.
  final String title;

  /// Every theme the user can pick, usually `AppThemeVariant.values`.
  final List<ThemeVariant> themeVariants;

  /// Used when no theme is saved, or the saved one no longer exists.
  final ThemeVariant fallbackThemeVariant;

  final ThemeData Function(ThemeVariant variant) lightTheme;
  final ThemeData Function(ThemeVariant variant) darkTheme;

  /// Creates the app's router. Called once, when the app widget is first created.
  final AppRouterConfig Function(AnyhooAuthCubit<AppUser> authCubit) routerBuilder;

  /// The id of [user], which the shell hands to the repository bundle as the signed-in user.
  final String Function(AppUser user) userIdOf;

  /// Repository providers for the app's repositories. They are rebuilt for each
  /// signed-in user, so anything cached in them is dropped on sign-out.
  /// The shell itself provides the repository bundle and `Arguments`.
  final List<RepositoryProvider<dynamic>> Function(AppRepositories repositories)? repositoryProviders;

  /// Bloc providers for app-wide cubits, below [repositoryProviders] so they can read repositories.
  /// The shell itself provides the auth, logging, remote config and theme settings cubits.
  final List<BlocProvider<dynamic>> Function(AnyhooAuthCubit<AppUser> authCubit)? blocProviders;

  /// Wraps the whole app tree, outside the providers, so it is not rebuilt when
  /// the signed-in user changes. Use it for things that need the router, such as
  /// listening for share intents. [router] is what [routerBuilder] returned.
  final Widget Function(BuildContext context, AppRouterConfig router, Widget app)? wrapApp;

  /// Sets up translations before the first frame, for example `LocaleSettings.useDeviceLocale`.
  /// This is a callback because the translations are generated inside each app.
  final Future<void> Function()? initLocale;

  /// Wraps the whole app, for example in the generated `TranslationProvider`.
  final Widget Function(Widget child)? wrapRoot;

  /// The locale the `MaterialApp` should use, for example `TranslationProvider.of(context).flutterLocale`.
  final Locale? Function(BuildContext context)? localeOf;

  /// The cubit that keeps the in-app log records. The shell provides it to the widget tree.
  /// Pass the same cubit as [loggingConfiguration].
  final LoggingCubit loggingCubit;

  /// Constructing a [LoggingConfiguration] installs logging, so create it before calling
  /// `bootstrapApp`, with [loggingCubit] as its `loggingCubit`. The shell only keeps it here.
  final LoggingConfiguration loggingConfiguration;

  /// Runs [appRunner] inside error reporting. For Sentry, call `SentryFlutter.init(..., appRunner: appRunner)`.
  /// Leave null to run without error reporting.
  final Future<void> Function(Future<void> Function() appRunner)? runWithErrorReporting;

  /// Called once the repositories and remote config exist, before the first frame.
  final FutureOr<void> Function(
    AppRepositories repositories,
    RemoteConfigCubit<AppRemoteConfigValues> remoteConfigCubit,
  )?
  onServicesReady;
}
