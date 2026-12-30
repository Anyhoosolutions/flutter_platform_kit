/// Push notifications with FCM: permission, device registration, message streams
/// and a background handler. `NotificationsFeature` lists it in an app's feature list. Routing stays in the app.
library;

export 'src/background_handler.dart';
export 'src/device_registration_repository.dart';
export 'src/fake_notification_service.dart';
export 'src/feature/notification_settings.dart';
export 'src/feature/notifications_feature.dart';
export 'src/feature/push_notifications.dart';
export 'src/firebase_notification_service.dart';
export 'src/install_id_store.dart';
export 'src/notification_channel_spec.dart';
export 'src/notification_permission_status.dart';
export 'src/notification_registrar.dart';
export 'src/notification_service.dart';
export 'src/settings/notification_preferences_repository.dart';
export 'src/settings/notification_settings_cubit.dart';
export 'src/settings/notification_settings_section.dart';
export 'src/settings/notification_settings_state.dart';
export 'src/settings/notification_settings_strings.dart';
