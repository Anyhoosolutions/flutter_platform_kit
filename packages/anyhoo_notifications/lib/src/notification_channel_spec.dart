/// An Android notification channel the app wants created.
///
/// There are no built-in channels: Android channels cannot be changed after they are
/// created, so the app owns the ids. Match `NotificationCategory.channelId`.
class NotificationChannelSpec {
  const NotificationChannelSpec({
    required this.id,
    required this.name,
    this.description,
    this.highImportance = true,
  });

  final String id;

  /// Shown to the user in the system settings, so it should be localised by the app.
  final String name;
  final String? description;

  /// High importance shows a heads-up banner; otherwise the default importance is used.
  final bool highImportance;
}
