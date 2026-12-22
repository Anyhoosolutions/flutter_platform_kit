import 'package:anyhoo_app_shell/src/app_environment.dart';
import 'package:anyhoo_models/anyhoo_models.dart';
import 'package:anyhoo_remote_config/anyhoo_remote_config.dart';

/// The part of an app's flavor profile the shell needs. The app's own `FlavorProfile` (with colors, Firebase
/// project id and so on) implements it.
abstract interface class AppFlavor {
  /// For example `prod` or `staging`.
  String get name;

  /// True for the staging flavor.
  bool get isStaging;
}

/// A ready-made base for an app's `EnvironmentConfig`: it answers [flavorName] and [isStaging] from the app's
/// [flavorProfile], so `FakeConfig` and `ProductionConfig` do not each repeat them.
///
/// ```dart
/// abstract class EnvironmentConfig extends FlavoredAppEnvironment<User, AppRemoteConfig, AppRepositories> {}
/// ```
///
/// It does not know about telemetry. An app that has `anyhoo_telemetry` keeps its own `Telemetry` getter.
abstract class FlavoredAppEnvironment<
  AppUser extends AnyhooUser,
  AppRemoteConfigValues extends AnyhooRemoteConfigValues<AppRemoteConfigValues>,
  AppRepositories extends SignedInUserBinder
>
    implements AppEnvironment<AppUser, AppRemoteConfigValues, AppRepositories> {
  /// The active flavor.
  AppFlavor get flavorProfile;

  @override
  String get flavorName => flavorProfile.name;

  @override
  bool get isStaging => flavorProfile.isStaging;
}
