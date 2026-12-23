/// What the app should do about its own version.
enum VersionGateStatus {
  /// Run normally.
  allowed,

  /// Below the recommended version: show a dismissible banner.
  updateRecommended,

  /// Below the minimum version: block the app.
  updateRequired,
}

/// A parsed `major.minor.patch`. Pre-release and build suffixes are dropped.
class ParsedVersion implements Comparable<ParsedVersion> {
  const ParsedVersion(this.major, this.minor, this.patch);

  final int major;
  final int minor;
  final int patch;

  @override
  int compareTo(ParsedVersion other) {
    if (major != other.major) return major.compareTo(other.major);
    if (minor != other.minor) return minor.compareTo(other.minor);
    return patch.compareTo(other.patch);
  }

  bool operator <(ParsedVersion other) => compareTo(other) < 0;

  @override
  bool operator ==(Object other) =>
      other is ParsedVersion && compareTo(other) == 0;

  @override
  int get hashCode => Object.hash(major, minor, patch);

  @override
  String toString() => '$major.$minor.$patch';
}

final _versionPattern = RegExp(
  r'^v?(\d+)\.(\d+)(?:\.(\d+))?(?:-[0-9A-Za-z.\-]+)?(?:\+[0-9A-Za-z.\-]+)?$',
);

/// Parses `1.4.0`, `1.4`, `v1.4.0`, `1.4.0-beta.1` and `1.4.0+46`. Returns null for anything else, including
/// `dev`, an empty string and null.
///
/// A pre-release suffix is ignored, so `1.4.0-beta` counts as `1.4.0`. That errs towards letting the user in.
ParsedVersion? parseVersion(String? text) {
  if (text == null) return null;
  final match = _versionPattern.firstMatch(text.trim());
  if (match == null) {
    return null;
  }
  final major = int.tryParse(match.group(1)!);
  final minor = int.tryParse(match.group(2)!);
  final patch = match.group(3) == null ? 0 : int.tryParse(match.group(3)!);
  if (major == null || minor == null || patch == null) return null;
  return ParsedVersion(major, minor, patch);
}

/// Decides what to do for a [current] app version.
///
/// **Fails open**: an empty, missing or unparsable [min] or [recommended] is ignored, so a typo in the console can
/// never lock users out. A [current] that does not parse (a `dev` build) is always [VersionGateStatus.allowed].
VersionGateStatus decideVersionGate({
  required String current,
  required String? min,
  required String? recommended,
}) {
  final now = parseVersion(current);
  if (now == null) return VersionGateStatus.allowed;

  final minimum = parseVersion(min);
  if (minimum != null && now < minimum) return VersionGateStatus.updateRequired;

  final advised = parseVersion(recommended);
  if (advised != null && now < advised) {
    return VersionGateStatus.updateRecommended;
  }

  return VersionGateStatus.allowed;
}
