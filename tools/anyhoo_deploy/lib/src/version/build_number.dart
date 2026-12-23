import 'app_version.dart';

enum BuildNumberSource {
  /// Explicit `+N` on the tag or `--build-number`.
  explicit,

  /// `max(latest in App Distribution, pubspec) + 1`.
  appDistribution,

  /// App Distribution could not be read; derived from pubspec + run number.
  fallback,
}

class BuildNumber {
  const BuildNumber(this.value, this.source, {this.warning});

  final int value;
  final BuildNumberSource source;

  /// Human-readable caveat to surface in logs and records.
  final String? warning;
}

class BuildNumberException implements Exception {
  BuildNumberException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Picks the build number for a mobile deploy. Pure: the caller does the App
/// Distribution lookup and passes the result in.
///
/// - [latestRemote]: highest build number already distributed for this app, or
///   null when the lookup failed (permissions, network).
/// - [explicit]: a build number the user insisted on (`v1.2.0+99`).
/// - [runNumber]: CI run number, used only when the lookup failed.
///
/// Rules (same as the previous per-repo workflows):
/// - explicit and not higher than latest → error, testers could not update in
///   place;
/// - otherwise `max(latest, pubspecBuild) + 1`;
/// - lookup failed → explicit, else `pubspecBuild + runNumber`, with a warning.
BuildNumber resolveMobileBuildNumber({required int pubspecBuild, int? latestRemote, int? explicit, int runNumber = 1}) {
  if (latestRemote != null) {
    if (explicit != null) {
      if (explicit <= latestRemote) {
        throw BuildNumberException(
          'Build number $explicit is not higher than the latest release '
          '($latestRemote); testers could not update in place. Use a higher '
          'number or leave it out.',
        );
      }
      return BuildNumber(explicit, BuildNumberSource.explicit);
    }
    final base = latestRemote > pubspecBuild ? latestRemote : pubspecBuild;
    return BuildNumber(base + 1, BuildNumberSource.appDistribution);
  }
  if (explicit != null) {
    return BuildNumber(
      explicit,
      BuildNumberSource.explicit,
      warning:
          'Could not read the latest App Distribution build number; '
          'using the explicit $explicit unchecked.',
    );
  }
  return BuildNumber(
    pubspecBuild + runNumber,
    BuildNumberSource.fallback,
    warning:
        'Could not read the latest App Distribution build number; '
        'fell back to pubspec build ($pubspecBuild) + run number ($runNumber).',
  );
}

String _two(int n) => n.toString().padLeft(2, '0');

/// Web has no build number: identify the release by UTC minute + commit,
/// e.g. `202612070515.abc1234`.
String webReleaseId(DateTime when, String shortCommit) {
  final u = when.toUtc();
  return '${u.year}${_two(u.month)}${_two(u.day)}${_two(u.hour)}${_two(u.minute)}'
      '.$shortCommit';
}

/// `1.2.3+202612070515.abc1234`: semver from pubspec plus [webReleaseId].
String webVersionLabel(AppVersion version, DateTime when, String shortCommit) =>
    '${version.name}+${webReleaseId(when, shortCommit)}';
