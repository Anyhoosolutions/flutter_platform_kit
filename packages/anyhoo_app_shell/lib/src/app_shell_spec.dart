import 'dart:async';

import 'package:anyhoo_app_shell/src/app_environment.dart';
import 'package:anyhoo_app_shell/src/features/anyhoo_feature.dart';
import 'package:anyhoo_app_shell/src/locale_info.dart';
import 'package:anyhoo_app_shell/src/logging_info.dart';
import 'package:anyhoo_app_shell/src/providers_info.dart';
import 'package:anyhoo_app_shell/src/theme/theme_info.dart';
import 'package:anyhoo_auth/anyhoo_auth.dart';
import 'package:anyhoo_models/anyhoo_models.dart';
import 'package:anyhoo_remote_config/anyhoo_remote_config.dart';
import 'package:flutter/material.dart';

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
class const AppShellSpec<
  AppUser extends AnyhooUser,
  AppRemoteConfigValues extends AnyhooRemoteConfigValues<AppRemoteConfigValues>,
  AppRepositories extends SignedInUserBinder,
  ThemeVariant extends Enum,
  AppRouterConfig extends RouterConfig<Object>
>({
  /// The app title. `(Staging)` is added in the staging flavor.
  required final String title,

  /// The themes the user can pick from.
  required final ThemeInfo<ThemeVariant> theme,

  /// Creates the app's router. Called once, when the app widget is first created.
  required final AppRouterConfig Function(AnyhooAuthCubit<AppUser> authCubit) routerBuilder,

  /// The logging the app has set up.
  required final LoggingInfo logging,

  /// The providers the app adds to the widget tree.
  final ProvidersInfo<AppUser, AppRepositories> providers = const ProvidersInfo(),

  /// The feature kits the app uses. The shell registers their providers; the app's router gets their pages from
  /// `features.match`.
  final List<AnyhooFeature> features = const [],

  /// The app's translations.
  final LocaleInfo locale = const LocaleInfo(),

  /// Passed to `MaterialApp.builder`, so it runs inside the theme, localizations and router. Use it to wrap every
  /// page, for example in an overlay or a `SafeArea`. The child is the current page, null before the first route.
  final Widget Function(BuildContext context, Widget? child)? materialAppBuilder,

  /// Wraps the whole app tree, outside the providers, so it is not rebuilt when
  /// the signed-in user changes. Use it for things that need the router, such as
  /// listening for share intents. [router] is what [routerBuilder] returned.
  final Widget Function(BuildContext context, AppRouterConfig router, Widget app)? wrapApp,

  /// Runs [appRunner] inside error reporting. For Sentry, call `SentryFlutter.init(..., appRunner: appRunner)`.
  /// Leave null to run without error reporting.
  final Future<void> Function(Future<void> Function() appRunner)? runWithErrorReporting,

  /// Called once the repositories and remote config exist, before the first frame.
  final FutureOr<void> Function(
    AppRepositories repositories,
    RemoteConfigCubit<AppRemoteConfigValues> remoteConfigCubit,
  )?
  onServicesReady,
});
