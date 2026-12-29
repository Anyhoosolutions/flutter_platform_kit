/// Strings for `NotificationSettingsSection`. All required, so a string added later fails to
/// compile in apps until it is mapped. Category labels come from the app, not from here.
class NotificationSettingsStrings {
  const NotificationSettingsStrings({
    required this.title,
    required this.masterLabel,
    required this.categoriesHeading,
    required this.deniedMessage,
    required this.openSystemSettings,
    required this.errorMessage,
  });

  /// Card title, for example "Notifications".
  final String title;

  /// Label of the master switch, for example "Push notifications".
  final String masterLabel;

  /// Heading above the per-category switches, for example "Notify me about".
  final String categoriesHeading;

  /// Shown when the system permission was refused.
  final String deniedMessage;

  /// Button that opens the system settings.
  final String openSystemSettings;

  /// Shown when a change could not be saved.
  final String errorMessage;
}
