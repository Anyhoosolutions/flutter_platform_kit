enum BumpKind { major, minor, patch }

/// A Flutter-style version: `1.2.3`, `1.2.3-beta.1` or `1.2.3+45`.
class AppVersion {
  const AppVersion(this.major, this.minor, this.patch,
      {this.preRelease, this.build});

  final int major;
  final int minor;
  final int patch;
  final String? preRelease;

  /// The part after `+` (Android versionCode / iOS build number).
  final int? build;

  static final RegExp _pattern =
      RegExp(r'^(\d+)\.(\d+)\.(\d+)(?:-([0-9A-Za-z.-]+))?(?:\+(\d+))?$');

  static AppVersion? tryParse(String text) {
    final m = _pattern.firstMatch(text.trim());
    if (m == null) return null;
    return AppVersion(
      int.parse(m[1]!),
      int.parse(m[2]!),
      int.parse(m[3]!),
      preRelease: m[4],
      build: m[5] == null ? null : int.parse(m[5]!),
    );
  }

  static AppVersion parse(String text) =>
      tryParse(text) ?? (throw FormatException('Not a version: "$text"'));

  /// `1.2.3` or `1.2.3-beta.1`, without the build number.
  String get name =>
      '$major.$minor.$patch${preRelease == null ? '' : '-$preRelease'}';

  AppVersion withBuild(int? build) =>
      AppVersion(major, minor, patch, preRelease: preRelease, build: build);

  /// Next release. Drops any pre-release suffix and keeps the build number;
  /// the real build number is assigned at deploy time anyway.
  AppVersion bump(BumpKind kind) => switch (kind) {
        BumpKind.major => AppVersion(major + 1, 0, 0, build: build),
        BumpKind.minor => AppVersion(major, minor + 1, 0, build: build),
        BumpKind.patch => AppVersion(major, minor, patch + 1, build: build),
      };

  @override
  String toString() => build == null ? name : '$name+$build';

  @override
  bool operator ==(Object other) =>
      other is AppVersion &&
      other.major == major &&
      other.minor == minor &&
      other.patch == patch &&
      other.preRelease == preRelease &&
      other.build == build;

  @override
  int get hashCode => Object.hash(major, minor, patch, preRelease, build);
}

final RegExp _pubspecVersionLine =
    RegExp(r'^version:\s*(\S+)[ \t]*$', multiLine: true);

/// Reads the top-level `version:` of a pubspec without a YAML round trip.
AppVersion readPubspecVersion(String pubspecText) {
  final m = _pubspecVersionLine.firstMatch(pubspecText);
  if (m == null) {
    throw const FormatException('pubspec.yaml has no top-level version: line');
  }
  return AppVersion.parse(m[1]!);
}

/// Returns [pubspecText] with the version line replaced, leaving every other
/// byte (comments, ordering) alone.
String writePubspecVersion(String pubspecText, AppVersion version) {
  if (!_pubspecVersionLine.hasMatch(pubspecText)) {
    throw const FormatException('pubspec.yaml has no top-level version: line');
  }
  return pubspecText.replaceFirst(_pubspecVersionLine, 'version: $version');
}
