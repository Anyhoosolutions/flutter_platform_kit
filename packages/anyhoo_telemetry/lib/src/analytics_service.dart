/// App-level analytics. Features depend on this interface, never on `firebase_analytics`
/// directly, so fake data runs, goldens and widget tests never talk to Firebase.
///
/// Read it with `context.read<AnalyticsService>()`.
abstract class AnalyticsService {
  Future<void> logEvent(String name, {Map<String, Object>? parameters});

  Future<void> logScreenView(String screenName);

  Future<void> setUserId(String? userId);
}

/// Used by fake data, tests and goldens. Does nothing.
class NoopAnalyticsService implements AnalyticsService {
  const NoopAnalyticsService();

  @override
  Future<void> logEvent(String name, {Map<String, Object>? parameters}) async {}

  @override
  Future<void> logScreenView(String screenName) async {}

  @override
  Future<void> setUserId(String? userId) async {}
}
