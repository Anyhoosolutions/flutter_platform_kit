import 'package:anyhoo_app_shell/src/anyhoo_app_shell.dart';
import 'package:anyhoo_app_shell/src/app_environment.dart';
import 'package:anyhoo_app_shell/src/app_shell_spec.dart';
import 'package:anyhoo_app_shell/src/theme/theme_settings_cubit.dart';
import 'package:anyhoo_app_shell/src/theme/theme_settings_repository.dart';
import 'package:anyhoo_core/anyhoo_core.dart';
import 'package:anyhoo_models/anyhoo_models.dart';
import 'package:anyhoo_remote_config/anyhoo_remote_config.dart';
import 'package:flutter/material.dart';

/// Starts an app, in the order every Anyhoo app uses:
///
/// 1. Flutter binding, then [AppShellSpec.runWithErrorReporting] if given.
/// 2. Translations ([AppShellSpec.initLocale]) and launch arguments.
/// 3. [AppEnvironment.initializeInfrastructure], then logging.
/// 4. Repositories, auth and remote config from [environment].
/// 5. The saved theme, read before `runApp` so the first frame uses it.
/// 6. `runApp` with [AnyhooAppShell].
///
/// Pass [themeSettingsRepository] to replace the on-device storage of the theme, for tests.
Future<void> bootstrapApp<
  AppUser extends AnyhooUser,
  AppRemoteConfigValues extends AnyhooRemoteConfigValues<AppRemoteConfigValues>,
  AppRepositories extends SignedInUserBinder,
  ThemeVariant extends Enum,
  AppRouterConfig extends RouterConfig<Object>
>({
  required AppEnvironment<AppUser, AppRemoteConfigValues, AppRepositories> environment,
  required AppShellSpec<AppUser, AppRemoteConfigValues, AppRepositories, ThemeVariant, AppRouterConfig> spec,
  ThemeSettingsRepository<ThemeVariant>? themeSettingsRepository,
}) async {
  WidgetsFlutterBinding.ensureInitialized();

  Future<void> start() => _start(environment, spec, themeSettingsRepository);

  final runWithErrorReporting = spec.runWithErrorReporting;
  if (runWithErrorReporting == null) {
    await start();
  } else {
    await runWithErrorReporting(start);
  }
}

Future<void> _start<
  AppUser extends AnyhooUser,
  AppRemoteConfigValues extends AnyhooRemoteConfigValues<AppRemoteConfigValues>,
  AppRepositories extends SignedInUserBinder,
  ThemeVariant extends Enum,
  AppRouterConfig extends RouterConfig<Object>
>(
  AppEnvironment<AppUser, AppRemoteConfigValues, AppRepositories> environment,
  AppShellSpec<AppUser, AppRemoteConfigValues, AppRepositories, ThemeVariant, AppRouterConfig> spec,
  ThemeSettingsRepository<ThemeVariant>? themeSettingsRepository,
) async {
  await spec.initLocale?.call();

  final arguments = await ArgumentsParser.getArguments();

  await environment.initializeInfrastructure(arguments);

  final (loggingCubit, _) = spec.logging.build();
  final repositories = await environment.repositories();
  final authCubit = await environment.getAuthCubit();
  final remoteConfigCubit = await environment.createRemoteConfigCubit();
  await spec.onServicesReady?.call(repositories, remoteConfigCubit);

  // Read the saved theme before runApp so the first frame uses it.
  final themeSettingsCubit = ThemeSettingsCubit<ThemeVariant>(
    themeSettingsRepository ??
        await SharedPreferencesThemeSettingsRepository.create<ThemeVariant>(
          variants: spec.themeVariants,
          fallback: spec.fallbackThemeVariant,
        ),
  );

  final app = AnyhooAppShell<AppUser, AppRemoteConfigValues, AppRepositories, ThemeVariant, AppRouterConfig>(
    spec: spec,
    isStaging: environment.isStaging,
    authCubit: authCubit,
    arguments: arguments,
    repositories: repositories,
    loggingCubit: loggingCubit,
    remoteConfigCubit: remoteConfigCubit,
    themeSettingsCubit: themeSettingsCubit,
  );
  runApp(spec.wrapRoot?.call(app) ?? app);
}
