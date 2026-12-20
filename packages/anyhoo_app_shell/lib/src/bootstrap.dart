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
  U extends AnyhooUser,
  C extends AnyhooRemoteConfigValues<C>,
  R extends SignedInUserBinder,
  V extends Enum,
  RC extends RouterConfig<Object>
>({
  required AppEnvironment<U, C, R> environment,
  required AppShellSpec<U, C, R, V, RC> spec,
  ThemeSettingsRepository<V>? themeSettingsRepository,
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
  U extends AnyhooUser,
  C extends AnyhooRemoteConfigValues<C>,
  R extends SignedInUserBinder,
  V extends Enum,
  RC extends RouterConfig<Object>
>(
  AppEnvironment<U, C, R> environment,
  AppShellSpec<U, C, R, V, RC> spec,
  ThemeSettingsRepository<V>? themeSettingsRepository,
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
  final themeSettingsCubit = ThemeSettingsCubit<V>(
    themeSettingsRepository ??
        await SharedPreferencesThemeSettingsRepository.create<V>(
          variants: spec.themeVariants,
          fallback: spec.fallbackThemeVariant,
        ),
  );

  final app = AnyhooAppShell<U, C, R, V, RC>(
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
