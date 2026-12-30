import 'package:anyhoo_auth/anyhoo_auth.dart';
import 'package:anyhoo_design_system/anyhoo_design_system.dart';
import 'package:anyhoo_models/anyhoo_models.dart';
import 'package:anyhoo_notifications/src/feature/push_notifications.dart';
import 'package:anyhoo_notifications/src/settings/notification_settings_cubit.dart';
import 'package:anyhoo_notifications/src/settings/notification_settings_section.dart';
import 'package:anyhoo_notifications/src/settings/notification_settings_strings.dart';
import 'package:anyhoo_notifications_models/anyhoo_notifications_models.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// The notification settings card for the app's Settings page: `NotificationSettingsSection` with its cubit made and
/// loaded for the signed-in user, and a permission granted in the system settings picked up when the app comes back.
///
/// Hidden where push is not set up, and while there is no signed-in user. Needs `NotificationsFeature` in the app's
/// features. [AppUser] is the app's user type, the same one its `AnyhooAuthCubit` has.
class NotificationSettings<AppUser extends AnyhooUser> extends StatefulWidget {
  const NotificationSettings({
    super.key,
    required this.strings,
    required this.categoryLabel,
    this.padding = const EdgeInsets.only(
      bottom: DesignTokens.spacingMd,
      left: DesignTokens.spacingMd,
      right: DesignTokens.spacingMd,
    ),
  });

  final NotificationSettingsStrings strings;

  /// The text for a category, localised by the app.
  final String Function(NotificationCategory category) categoryLabel;

  final EdgeInsetsGeometry padding;

  @override
  State<NotificationSettings<AppUser>> createState() => _NotificationSettingsState<AppUser>();
}

class _NotificationSettingsState<AppUser extends AnyhooUser> extends State<NotificationSettings<AppUser>> {
  NotificationSettingsCubit? _cubit;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: () => _cubit?.refreshPermission());
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _cubit?.close();
    super.dispose();
  }

  NotificationSettingsCubit? _cubitFor(BuildContext context) {
    final existing = _cubit;
    if (existing != null) return existing;
    final push = context.read<PushNotifications>();
    final registrar = push.registrar;
    if (registrar == null) return null;
    final user = context.read<AnyhooAuthCubit<AppUser>>().state.user;
    if (user == null) return null;
    return _cubit = NotificationSettingsCubit(
      service: push.service,
      registrar: registrar,
      preferences: push.preferences,
      categories: push.categories,
    )..load(user.id);
  }

  @override
  Widget build(BuildContext context) {
    final cubit = _cubitFor(context);
    if (cubit == null) return const SizedBox.shrink();
    return Padding(
      padding: widget.padding,
      child: BlocProvider.value(
        value: cubit,
        child: NotificationSettingsSection(strings: widget.strings, categoryLabel: widget.categoryLabel),
      ),
    );
  }
}
