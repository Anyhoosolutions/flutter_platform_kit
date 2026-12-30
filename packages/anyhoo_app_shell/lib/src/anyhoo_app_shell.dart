import 'package:anyhoo_app_shell/src/app_environment.dart';
import 'package:anyhoo_app_shell/src/app_shell_spec.dart';
import 'package:anyhoo_app_shell/src/staging_banner.dart';
import 'package:anyhoo_app_shell/src/theme/theme_settings_cubit.dart';
import 'package:anyhoo_app_shell/src/theme/theme_settings_state.dart';
import 'package:anyhoo_auth/anyhoo_auth.dart';
import 'package:anyhoo_core/anyhoo_core.dart';
import 'package:anyhoo_logging/anyhoo_logging.dart';
import 'package:anyhoo_models/anyhoo_models.dart';
import 'package:anyhoo_remote_config/anyhoo_remote_config.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// The root widget of an Anyhoo app.
///
/// Provides the auth, logging, remote config and theme settings cubits, and
/// rebuilds the repository and bloc providers whenever the signed-in user
/// changes, so nothing from one user leaks to the next. Then it builds a
/// `MaterialApp.router` that follows the saved theme. A staging build gets a [StagingBanner] over every page.
///
/// Normally created by `bootstrapApp`. Create it directly in tests and goldens.
class AnyhooAppShell<
  AppUser extends AnyhooUser,
  AppRemoteConfigValues extends AnyhooRemoteConfigValues<AppRemoteConfigValues>,
  AppRepositories extends SignedInUserBinder,
  ThemeVariant extends Enum,
  AppRouterConfig extends RouterConfig<Object>
>
    extends StatefulWidget {
  const AnyhooAppShell({
    super.key,
    required this.spec,
    required this.isStaging,
    this.bannerLocation = BannerLocation.bottomStart,
    required this.authCubit,
    required this.arguments,
    required this.repositories,
    required this.remoteConfigCubit,
    required this.themeSettingsCubit,
  });

  final AppShellSpec<AppUser, AppRemoteConfigValues, AppRepositories, ThemeVariant, AppRouterConfig> spec;
  final bool isStaging;

  /// Where the staging ribbon sits. Apps whose top bar has controls in a corner can move it.
  final BannerLocation bannerLocation;

  final AnyhooAuthCubit<AppUser> authCubit;
  final Arguments arguments;
  final AppRepositories repositories;
  final RemoteConfigCubit<AppRemoteConfigValues> remoteConfigCubit;
  final ThemeSettingsCubit<ThemeVariant> themeSettingsCubit;

  @override
  State<AnyhooAppShell<AppUser, AppRemoteConfigValues, AppRepositories, ThemeVariant, AppRouterConfig>> createState() =>
      _AnyhooAppShellState<AppUser, AppRemoteConfigValues, AppRepositories, ThemeVariant, AppRouterConfig>();
}

class _AnyhooAppShellState<
  AppUser extends AnyhooUser,
  AppRemoteConfigValues extends AnyhooRemoteConfigValues<AppRemoteConfigValues>,
  AppRepositories extends SignedInUserBinder,
  ThemeVariant extends Enum,
  AppRouterConfig extends RouterConfig<Object>
>
    extends State<AnyhooAppShell<AppUser, AppRemoteConfigValues, AppRepositories, ThemeVariant, AppRouterConfig>> {
  late final AppRouterConfig _router;

  @override
  void initState() {
    super.initState();
    _router = widget.spec.routerBuilder(widget.authCubit);
  }

  @override
  Widget build(BuildContext context) {
    final spec = widget.spec;

    final materialApp = BlocBuilder<ThemeSettingsCubit<ThemeVariant>, ThemeSettingsState<ThemeVariant>>(
      builder: (context, themeSettings) => MaterialApp.router(
        title: widget.isStaging ? '${spec.title} (Staging)' : spec.title,
        theme: spec.theme.lightTheme(themeSettings.variant),
        darkTheme: spec.theme.darkTheme(themeSettings.variant),
        themeMode: themeSettings.mode,
        locale: spec.locale.localeOf?.call(context),
        routerConfig: _router,
        builder: (context, child) {
          final page = spec.materialAppBuilder?.call(context, child) ?? child ?? const SizedBox.shrink();
          return widget.isStaging ? StagingBanner(location: widget.bannerLocation, child: page) : page;
        },
      ),
    );

    final app = BlocProvider<AnyhooAuthCubit<AppUser>>.value(
      value: widget.authCubit,
      child: BlocBuilder<AnyhooAuthCubit<AppUser>, AnyhooAuthState<AppUser>>(
        builder: (context, authState) {
          final user = authState.user;
          final userId = user?.id;
          widget.repositories.bindSignedInUser(userId);
          return MultiRepositoryProvider(
            // A new key makes every provider below start again for the new user.
            key: ValueKey(userId),
            providers: [
              RepositoryProvider<AppRepositories>.value(value: widget.repositories),
              RepositoryProvider<Arguments>.value(value: widget.arguments),
              ...?spec.providers.repositories?.call(widget.repositories),
              // After the app's, so a feature can read what the app provides.
              for (final feature in spec.features) ...feature.repositories(),
            ],
            child: MultiBlocProvider(
              providers: [
                BlocProvider<AnyhooAuthCubit<AppUser>>.value(value: widget.authCubit),
                BlocProvider<LoggingCubit>.value(value: widget.spec.logging.cubit),
                BlocProvider<RemoteConfigCubit<AppRemoteConfigValues>>.value(value: widget.remoteConfigCubit),
                BlocProvider<ThemeSettingsCubit<ThemeVariant>>.value(value: widget.themeSettingsCubit),
                // Before the app's, so the app's cubits can read a feature's.
                for (final feature in spec.features) ...feature.blocs(widget.authCubit),
                ...?spec.providers.blocs?.call(widget.authCubit),
              ],
              // Below the providers, so a feature can read them when it wraps the app.
              child: Builder(
                builder: (context) {
                  Widget child = materialApp;
                  for (final feature in spec.features.reversed) {
                    child = feature.wrapBelowProviders(context, child);
                  }
                  return child;
                },
              ),
            ),
          );
        },
      ),
    );

    // Outside the providers. The first feature is the outermost, and the app's own wrapper goes around them all.
    Widget wrapped = app;
    for (final feature in spec.features.reversed) {
      wrapped = feature.wrapApp(context, _router, wrapped);
    }
    return spec.wrapApp?.call(context, _router, wrapped) ?? wrapped;
  }
}
