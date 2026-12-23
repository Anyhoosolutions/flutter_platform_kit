import 'package:anyhoo_notifications_models/src/notification_category.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'notification_preferences.freezed.dart';
part 'notification_preferences.g.dart';

/// Which categories a user wants pushes for. Stored at `users/{uid}/settings/notifications`,
/// where both the app and Cloud Functions can read it.
@freezed
abstract class NotificationPreferences with _$NotificationPreferences {
  const NotificationPreferences._();

  const factory NotificationPreferences({
    /// Category id to the user's choice. A category that is missing uses its default.
    @Default({}) Map<String, bool> categories,
  }) = _NotificationPreferences;

  factory NotificationPreferences.fromJson(Map<String, dynamic> json) =>
      _$NotificationPreferencesFromJson(json);

  /// Whether the user wants pushes for [category].
  bool isEnabled(NotificationCategory category) =>
      categories[category.id] ?? category.defaultEnabled;

  /// Returns a copy with the choice for [categoryId] set.
  NotificationPreferences setEnabled(String categoryId, bool enabled) =>
      copyWith(categories: {...categories, categoryId: enabled});
}
