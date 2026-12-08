/// What a deploy ships. Mobile targets have build numbers, web does not.
enum DeployTarget {
  android,
  ios,

  /// iOS build exported for the App Store and uploaded to TestFlight. Local
  /// only for now, like [macos].
  testflight,

  /// macOS build archived, exported as a signed `.pkg` for the Mac App Store
  /// and uploaded to TestFlight. Local only, like [testflight].
  macosTestflight,

  /// Built and installed on the machine running the tool (never in CI).
  macos,
  web,

  /// Firebase backend: functions, Firestore rules/indexes, Storage rules.
  backend,

  /// Widgetbook, built as a web app and deployed to its own hosting target.
  widgetbook,

  /// Firebase Remote Config template. Publishing replaces the whole live
  /// template, so it is its own deliberate deploy (not a backend product).
  remoteconfig;

  bool get isMobile =>
      this == android ||
      this == ios ||
      this == testflight ||
      this == macosTestflight;

  /// Uploads to TestFlight, whose build numbers come from App Store Connect.
  bool get isTestflight => this == testflight || this == macosTestflight;

  /// Mobile builds get a monotonically increasing build number from App
  /// Distribution. Everything else is identified by date + commit.
  bool get hasBuildNumber => isMobile;

  static DeployTarget? tryParse(String value) {
    for (final t in values) {
      if (t.name == value) return t;
    }
    return null;
  }

  /// The closest target name to a misspelled [value] (e.g. `androd` ->
  /// `android`), or null when nothing is close.
  static String? suggest(String value) {
    String? best;
    var bestDistance = 3;
    for (final t in values) {
      final d = _distance(value.toLowerCase(), t.name);
      if (d < bestDistance) {
        best = t.name;
        bestDistance = d;
      }
    }
    return best;
  }

  /// " Did you mean 'android'?" or an empty string.
  static String didYouMean(String value) {
    final s = suggest(value);
    return s == null ? '' : " Did you mean '$s'?";
  }

  static int _distance(String a, String b) {
    var prev = List<int>.generate(b.length + 1, (i) => i);
    for (var i = 1; i <= a.length; i++) {
      final cur = <int>[i];
      for (var j = 1; j <= b.length; j++) {
        final cost = a[i - 1] == b[j - 1] ? 0 : 1;
        cur.add([prev[j] + 1, cur[j - 1] + 1, prev[j - 1] + cost]
            .reduce((x, y) => x < y ? x : y));
      }
      prev = cur;
    }
    return prev.last;
  }
}
