import 'package:anyhoo_telemetry/src/analytics_service.dart';
import 'package:firebase_analytics/firebase_analytics.dart';

/// Firebase Analytics implementation. Only create it after `Firebase.initializeApp`.
///
/// Whether anything is collected is decided by `Telemetry.attachFirebase`.
class FirebaseAnalyticsService implements AnalyticsService {
  FirebaseAnalyticsService({FirebaseAnalytics? analytics}) : _analytics = analytics ?? FirebaseAnalytics.instance;

  final FirebaseAnalytics _analytics;

  @override
  Future<void> logEvent(String name, {Map<String, Object>? parameters}) {
    return _analytics.logEvent(name: name, parameters: parameters);
  }

  @override
  Future<void> logScreenView(String screenName) {
    return _analytics.logScreenView(screenName: screenName);
  }

  @override
  Future<void> setUserId(String? userId) => _analytics.setUserId(id: userId);
}
