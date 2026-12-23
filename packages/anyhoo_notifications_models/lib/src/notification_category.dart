import 'package:freezed_annotation/freezed_annotation.dart';

part 'notification_category.freezed.dart';
part 'notification_category.g.dart';

/// A type of event an app can notify about, such as `training_published`.
///
/// The app declares its own list; the package has no built-in categories. The user
/// decides per category whether to get pushes (see `NotificationPreferences`). The
/// label shown to the user comes from the app's strings, not from here.
@freezed
abstract class NotificationCategory with _$NotificationCategory {
  const factory NotificationCategory({
    /// Stable id, stored in preferences and sent with every notification.
    /// Never rename one that has shipped.
    required String id,

    /// Used until the user makes a choice, so adding a category in a later
    /// release needs no migration.
    @Default(true) bool defaultEnabled,

    /// Android notification channel for this category. Channels cannot be changed
    /// after creation, so the app owns the ids.
    String? channelId,
  }) = _NotificationCategory;

  factory NotificationCategory.fromJson(Map<String, dynamic> json) =>
      _$NotificationCategoryFromJson(json);
}
