/// What a deploy ships. Mobile targets have build numbers, web does not.
enum DeployTarget {
  android,
  ios,
  web,

  /// Firebase backend: functions, Firestore rules/indexes, Storage rules.
  backend,

  /// Widgetbook, built as a web app and deployed to its own hosting target.
  widgetbook,

  /// Firebase Remote Config template. Publishing replaces the whole live
  /// template, so it is its own deliberate deploy (not a backend product).
  remoteconfig;

  bool get isMobile => this == android || this == ios;

  /// Mobile builds get a monotonically increasing build number from App
  /// Distribution. Everything else is identified by date + commit.
  bool get hasBuildNumber => isMobile;

  static DeployTarget? tryParse(String value) {
    for (final t in values) {
      if (t.name == value) return t;
    }
    return null;
  }
}
