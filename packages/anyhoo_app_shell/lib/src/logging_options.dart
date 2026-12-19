import 'package:anyhoo_logging/anyhoo_logging.dart';
import 'package:flutter/foundation.dart';
import 'package:logging/logging.dart';

/// How the app wants logging set up at startup.
class LoggingOptions {
  const LoggingOptions({
    this.maxLogs = 10,
    this.logLevel,
    this.loggersAtInfo = const [],
    this.loggersAtWarning = const ['Kaisel'],
    this.loggersAtSevere = const [],
    this.sentryService,
    this.sentryLogLevelFilter,
  });

  /// How many log records the in-app [LoggingCubit] keeps.
  final int maxLogs;

  /// The root log level. Defaults to everything in debug builds and warnings otherwise.
  final Level? logLevel;

  final List<String> loggersAtInfo;
  final List<String> loggersAtWarning;
  final List<String> loggersAtSevere;

  /// Forwards logs to error reporting. See [LoggingConfiguration.sentryService].
  final SentryService? sentryService;
  final Level? sentryLogLevelFilter;

  /// Creates the cubit and installs the logging configuration.
  (LoggingCubit, LoggingConfiguration) build() {
    final loggingCubit = LoggingCubit(maxLogs: maxLogs);
    final configuration = LoggingConfiguration(
      logLevel: logLevel ?? (kDebugMode ? Level.ALL : Level.WARNING),
      loggersAtInfo: loggersAtInfo,
      loggersAtWarning: loggersAtWarning,
      loggersAtSevere: loggersAtSevere,
      loggingCubit: loggingCubit,
      sentryService: sentryService,
      sentryLogLevelFilter: sentryLogLevelFilter,
    );
    return (loggingCubit, configuration);
  }
}
