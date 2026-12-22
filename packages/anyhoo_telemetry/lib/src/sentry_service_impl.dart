import 'package:anyhoo_logging/anyhoo_logging.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

/// Sends what packages report through [SentryHelper] to Sentry.
///
/// Sentry must already be initialized, which `Telemetry.runWithErrorReporting` does.
class SentryServiceImpl implements SentryService {
  const SentryServiceImpl();

  @override
  Future<void> captureException(
    Object error, {
    StackTrace? stackTrace,
    Map<String, dynamic>? extraInfo,
    bool fatal = false,
  }) async {
    await Sentry.captureException(
      error,
      stackTrace: stackTrace,
      withScope: (scope) {
        scope.level = fatal ? SentryLevel.fatal : SentryLevel.error;
        extraInfo?.forEach(scope.setContexts);
      },
    );
  }

  @override
  Future<void> captureMessage(String message, {String level = 'error', Map<String, dynamic>? extraInfo}) async {
    await Sentry.captureMessage(
      message,
      level: _levelFrom(level),
      withScope: (scope) => extraInfo?.forEach(scope.setContexts),
    );
  }

  @override
  void addBreadcrumb({required String message, String? category, String level = 'info'}) {
    Sentry.addBreadcrumb(Breadcrumb(message: message, category: category, level: _levelFrom(level)));
  }

  @override
  void setUser({String? id, String? email, String? username, Map<String, dynamic>? data}) {
    Sentry.configureScope((scope) => scope.setUser(SentryUser(id: id, email: email, username: username, data: data)));
  }

  @override
  void clearUser() {
    Sentry.configureScope((scope) => scope.setUser(null));
  }

  @override
  void setTag(String key, String value) {
    Sentry.configureScope((scope) => scope.setTag(key, value));
  }

  @override
  void setContexts(String key, dynamic value) {
    Sentry.configureScope((scope) => scope.setContexts(key, value));
  }

  static SentryLevel _levelFrom(String level) => switch (level.toLowerCase()) {
    'fatal' => SentryLevel.fatal,
    'warning' || 'warn' => SentryLevel.warning,
    'info' => SentryLevel.info,
    'debug' => SentryLevel.debug,
    _ => SentryLevel.error,
  };
}
