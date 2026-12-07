import 'dart:convert';

import '../version/build_number.dart';

/// What `build` leaves behind and `deploy` consumes: exactly which artifact was
/// built, from which commit, as which version.
///
/// Because deploy reads this instead of recomputing, a retried deploy uploads
/// the same binary with the same build number.
class DeployManifest {
  const DeployManifest({
    required this.target,
    required this.flavor,
    required this.versionName,
    required this.buildNumber,
    required this.buildNumberSource,
    required this.commit,
    required this.branch,
    required this.dirty,
    required this.createdAt,
    required this.toolVersion,
    this.artifact,
    this.artifactSha256,
    this.warning,
  });

  static const int schema = 1;

  final String target;
  final String flavor;
  final String versionName;

  /// Null for targets without a build number.
  final int? buildNumber;
  final BuildNumberSource? buildNumberSource;
  final String commit;
  final String branch;
  final bool dirty;
  final DateTime createdAt;
  final String toolVersion;

  /// Absolute path of the artifact (file or directory), if the build made one.
  final String? artifact;

  /// Null for directories (web bundles).
  final String? artifactSha256;
  final String? warning;

  Map<String, Object?> toJson() => {
        'schema': schema,
        'target': target,
        'flavor': flavor,
        'versionName': versionName,
        'buildNumber': buildNumber,
        'buildNumberSource': buildNumberSource?.name,
        'commit': commit,
        'branch': branch,
        'dirty': dirty,
        'createdAt': createdAt.toUtc().toIso8601String(),
        'toolVersion': toolVersion,
        'artifact': artifact,
        'artifactSha256': artifactSha256,
        'warning': warning,
      };

  String encode() => const JsonEncoder.withIndent('  ').convert(toJson());

  static DeployManifest decode(String text) {
    final j = jsonDecode(text) as Map<String, Object?>;
    if (j['schema'] != schema) {
      throw FormatException('Unsupported manifest schema ${j['schema']}');
    }
    final source = j['buildNumberSource'] as String?;
    return DeployManifest(
      target: j['target'] as String,
      flavor: j['flavor'] as String,
      versionName: j['versionName'] as String,
      buildNumber: j['buildNumber'] as int?,
      buildNumberSource:
          source == null ? null : BuildNumberSource.values.byName(source),
      commit: j['commit'] as String,
      branch: j['branch'] as String,
      dirty: j['dirty'] as bool,
      createdAt: DateTime.parse(j['createdAt'] as String),
      toolVersion: j['toolVersion'] as String,
      artifact: j['artifact'] as String?,
      artifactSha256: j['artifactSha256'] as String?,
      warning: j['warning'] as String?,
    );
  }
}
