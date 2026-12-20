import 'package:anyhoo_logging/anyhoo_logging.dart';

/// The logging an app has set up. Part of `AppShellSpec`.
///
/// Constructing a [LoggingConfiguration] installs logging, so create both objects
/// before calling `bootstrapApp`, and pass the same [cubit] to the configuration.
class const LoggingInfo({
  /// The cubit that keeps the in-app log records. The shell provides it to the widget tree.
  required final LoggingCubit cubit,

  /// Only kept here so it is not garbage collected. The shell does not use it.
  required final LoggingConfiguration configuration,
});
