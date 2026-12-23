abstract class AnyhooRemoteConfigService {
  /// Apply defaults and the last activated template, then fetch in the background.
  Future<void> setupRemoteConfig();

  /// Fetch now, respecting the minimum fetch interval, and notify if new values were activated. Never throws.
  Future<void> refresh();

  Future<Map<String, String>> getAll();

  /// Fires when a fetch or realtime update has been activated.
  Stream<void> getConfigUpdatesStream();

  Future<void> dispose();
}
