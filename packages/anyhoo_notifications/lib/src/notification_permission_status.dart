/// Whether the user has allowed notifications for this app.
enum NotificationPermissionStatus {
  /// Not asked yet, or the platform cannot tell.
  unknown,
  granted,

  /// The user said no. On iOS the system never asks again; send them to settings.
  denied,

  /// iOS only: delivered quietly, without alert or sound, until the user chooses.
  provisional;

  /// Whether pushes can reach this device.
  bool get canReceive => this == granted || this == provisional;
}
