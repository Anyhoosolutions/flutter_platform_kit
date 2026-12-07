import '../config/deploy_config.dart';
import '../config/target.dart';
import '../version/app_version.dart';

/// A parsed *trigger* tag, i.e. a human's intent to deploy:
///
/// - `v1.2.3`          every entry in the config's `tag_deploys`
/// - `android_v1.2.3`  only the android entries
/// - `ios_v1.2.3`, `web_v1.2.3`, `backend_v1.2.3`, `widgetbook_v1.2.3`,
///   `remoteconfig_v1.2.3`
/// - an optional `+N` fixes the mobile build number (`ios_v1.2.3+99`)
///
/// Not to be confused with *record* tags (`deployed/...`), which the tool
/// writes after a deploy and which never trigger anything.
class TagTrigger {
  const TagTrigger(this.version, {this.only});

  /// Version from the tag; [AppVersion.build] is the explicit `+N`, if any.
  final AppVersion version;

  /// Null = all targets in `tag_deploys`.
  final DeployTarget? only;

  static final RegExp _pattern = RegExp(
      r'^(?:(android|ios|web|backend|widgetbook|remoteconfig)_)?v(\d+\.\d+\.\d+(?:-[0-9A-Za-z.-]+)?(?:\+\d+)?)$');

  /// Returns null for tags that are not deploy triggers.
  static TagTrigger? tryParse(String tag) {
    final m = _pattern.firstMatch(tag);
    if (m == null) return null;
    final version = AppVersion.tryParse(m[2]!);
    if (version == null) return null;
    return TagTrigger(version,
        only: m[1] == null ? null : DeployTarget.tryParse(m[1]!));
  }

  /// The deployments this tag asks for. Throws [StateError] when the config
  /// has nothing to deploy for it, so a mistyped tag fails loudly instead of
  /// silently deploying nothing.
  List<TagDeploy> deploymentsFor(DeployConfig config) {
    final all = config.tagDeploys;
    final picked = only == null
        ? all
        : all.where((d) => d.target == only).toList(growable: false);
    if (picked.isEmpty) {
      final what = only == null
          ? 'tag_deploys'
          : "'${only!.name}' entries in tag_deploys";
      throw StateError(
          'No $what in the deploy config, so this tag deploys nothing.');
    }
    return picked;
  }
}

/// `deployed/android/prod/1.2.3+45`. Written after a successful (or failed,
/// with a `-failed` suffix elsewhere) deploy; used to find the last deployed
/// commit and to roll back.
String recordTagName(DeployTarget target, String flavor, String versionLabel) =>
    'deployed/${target.name}/$flavor/$versionLabel';

/// Glob matching every record tag of one target + flavor.
String recordTagPattern(DeployTarget target, String flavor) =>
    'deployed/${target.name}/$flavor/*';
