import 'dart:async';

import 'package:anyhoo_app_shell/src/app_environment.dart';
import 'package:anyhoo_app_shell/src/logging_options.dart';
import 'package:anyhoo_auth/anyhoo_auth.dart';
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
/// - [U] the app's user type
/// - [C] the app's remote config values
/// - [R] the app's repository bundle
/// - [V] the app's enum of themes
/// - [RC] the app's router config type
class AppShellSpec<
  U extends AnyhooUser,
  C extends AnyhooRemoteConfigValues<C>,
  R extends SignedInUserBinder,
  V extends Enum,
  RC extends RouterConfig<Object>
> {
  const AppShellSpec({
    required this.title,
    required this.themeVariants,
    required this.fallbackThemeVariant,
    required this.lightTheme,
    required this.darkTheme,
    required this.routerBuilder,
    required this.userIdOf,
    this.repositoryProviders,
    this.blocProviders,
    this.wrapApp,
    this.initLocale,
    this.wrapRoot,
    this.localeOf,
    this.logging = const LoggingOptions(),
    this.runWithErrorReporting,
    this.onServicesReady,
  });

  /// The app title. `(Staging)` is added in the staging flavor.
  final String title;

  /// Every theme the user can pick, usually `AppThemeVariant.values`.
  final List<V> themeVariants;

  /// Used when no theme is saved, or the saved one no longer exists.
  final V fallbackThemeVariant;

  final ThemeData Function(V variant) lightTheme;
  final ThemeData Function(V variant) darkTheme;

  /// Creates the app's router. Called once, when the app widget is first created.
  final RC Function(AnyhooAuthCubit<U> authCubit) routerBuilder;

  /// The id of [user], which the shell hands to the repository bundle as the signed-in user.
  final String Function(U user) userIdOf;

  /// Repository providers for the app's repositories. They are rebuilt for each
  /// signed-in user, so anything cached in them is dropped on sign-out.
  /// The shell itself provides the repository bundle `R` and `Arguments`.
  final List<RepositoryProvider<dynamic>> Function(R repositories)? repositoryProviders;

  /// Bloc providers for app-wide cubits, below [repositoryProviders] so they can read repositories.
  /// The shell itself provides the auth, logging, remote config and theme settings cubits.
  final List<BlocProvider<dynamic>> Function(AnyhooAuthCubit<U> authCubit)? blocProviders;

  /// Wraps the whole app tree, outside the providers, so it is not rebuilt when
  /// the signed-in user changes. Use it for things that need the router, such as
  /// listening for share intents. [router] is what [routerBuilder] returned.
  final Widget Function(BuildContext context, RC router, Widget app)? wrapApp;

  /// Sets up translations before the first frame, for example `LocaleSettings.useDeviceLocale`.
  /// This is a callback because the translations are generated inside each app.
  final Future<void> Function()? initLocale;

  /// Wraps the whole app, for example in the generated `TranslationProvider`.
  final Widget Function(Widget child)? wrapRoot;

  /// The locale the `MaterialApp` should use, for example `TranslationProvider.of(context).flutterLocale`.
  final Locale? Function(BuildContext context)? localeOf;

  final LoggingOptions logging;

  /// Runs [appRunner] inside error reporting. For Sentry, call `SentryFlutter.init(..., appRunner: appRunner)`.
  /// Leave null to run without error reporting.
  final Future<void> Function(Future<void> Function() appRunner)? runWithErrorReporting;

  /// Called once the repositories and remote config exist, before the first frame.
  final FutureOr<void> Function(R repositories, RemoteConfigCubit<C> remoteConfigCubit)? onServicesReady;
}
