import 'package:anyhoo_notifications/src/notification_permission_status.dart';
import 'package:anyhoo_notifications_models/anyhoo_notifications_models.dart';

class NotificationSettingsState {
  const NotificationSettingsState({
    this.isLoading = true,
    this.status = NotificationPermissionStatus.unknown,
    this.deviceEnabled = true,
    this.preferences = const NotificationPreferences(),
    this.hasError = false,
  });

  final bool isLoading;

  /// What the system says about permission.
  final NotificationPermissionStatus status;

  /// This device's master toggle, as stored in its registration.
  final bool deviceEnabled;

  final NotificationPreferences preferences;

  /// The last change could not be saved.
  final bool hasError;

  /// The master switch shows on only when pushes can actually arrive.
  bool get masterEnabled => status.canReceive && deviceEnabled;

  /// Permission was refused, so the app can only send the user to system settings.
  bool get needsSystemSettings => status == NotificationPermissionStatus.denied;

  NotificationSettingsState copyWith({
    bool? isLoading,
    NotificationPermissionStatus? status,
    bool? deviceEnabled,
    NotificationPreferences? preferences,
    bool? hasError,
  }) => NotificationSettingsState(
    isLoading: isLoading ?? this.isLoading,
    status: status ?? this.status,
    deviceEnabled: deviceEnabled ?? this.deviceEnabled,
    preferences: preferences ?? this.preferences,
    hasError: hasError ?? this.hasError,
  );

  @override
  bool operator ==(Object other) =>
      other is NotificationSettingsState &&
      other.isLoading == isLoading &&
      other.status == status &&
      other.deviceEnabled == deviceEnabled &&
      other.preferences == preferences &&
      other.hasError == hasError;

  @override
  int get hashCode =>
      Object.hash(isLoading, status, deviceEnabled, preferences, hasError);
}
