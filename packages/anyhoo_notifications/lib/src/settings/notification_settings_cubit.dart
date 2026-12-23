import 'package:anyhoo_notifications/src/notification_permission_status.dart';
import 'package:anyhoo_notifications/src/notification_registrar.dart';
import 'package:anyhoo_notifications/src/notification_service.dart';
import 'package:anyhoo_notifications/src/settings/notification_preferences_repository.dart';
import 'package:anyhoo_notifications/src/settings/notification_settings_state.dart';
import 'package:anyhoo_notifications_models/anyhoo_notifications_models.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:logging/logging.dart';

final _log = Logger('NotificationSettingsCubit');

/// Drives `NotificationSettingsSection`: the master toggle for this device, one toggle per
/// category the app declared, and the way to system settings when permission was refused.
class NotificationSettingsCubit extends Cubit<NotificationSettingsState> {
  NotificationSettingsCubit({
    required this._service,
    required this._registrar,
    required this._preferences,
    required this.categories,
  }) : super(const NotificationSettingsState());

  final NotificationService _service;
  final NotificationRegistrar _registrar;
  final NotificationPreferencesRepository _preferences;

  /// The app's event types, in the order they are shown.
  final List<NotificationCategory> categories;

  String? _uid;

  /// Loads the state for [uid]. Call again when the user changes.
  Future<void> load(String uid) async {
    _uid = uid;
    emit(const NotificationSettingsState());
    try {
      final status = await _service.getPermissionStatus();
      final preferences = await _preferences.get(uid);
      final registration = await _registrar.currentRegistration();
      emit(
        NotificationSettingsState(
          isLoading: false,
          status: status,
          deviceEnabled: registration?.notificationsEnabled ?? true,
          preferences: preferences,
        ),
      );
    } catch (e, stackTrace) {
      _log.warning('Could not load notification settings', e, stackTrace);
      emit(const NotificationSettingsState(isLoading: false, hasError: true));
    }
  }

  /// Call when the app comes back to the foreground, since the user may have changed
  /// the permission in system settings.
  Future<void> refreshPermission() async {
    final status = await _service.getPermissionStatus();
    if (status == state.status) return;
    emit(state.copyWith(status: status));
    if (status.canReceive) await _registrar.syncRegistration();
  }

  /// Turns pushes on or off for this device. Turning on asks for permission if it has
  /// not been asked yet. If it was refused, the state says so ([needsSystemSettings]).
  Future<void> setMasterEnabled(bool enabled) async {
    try {
      if (enabled) {
        var status = await _service.getPermissionStatus();
        if (status == NotificationPermissionStatus.unknown) {
          status = await _service.requestPermission();
        }
        emit(state.copyWith(status: status, hasError: false));
        if (!status.canReceive) return;
        await _registrar.setNotificationsEnabled(true);
        emit(state.copyWith(deviceEnabled: true));
      } else {
        await _registrar.setNotificationsEnabled(false);
        emit(state.copyWith(deviceEnabled: false, hasError: false));
      }
    } catch (e, stackTrace) {
      _log.warning('Could not change the master toggle', e, stackTrace);
      emit(state.copyWith(hasError: true));
    }
  }

  /// Saves the user's choice for one category.
  Future<void> setCategoryEnabled(String categoryId, bool enabled) async {
    final uid = _uid;
    if (uid == null) return;
    final previous = state.preferences;
    final updated = previous.setEnabled(categoryId, enabled);
    emit(state.copyWith(preferences: updated, hasError: false));
    try {
      await _preferences.save(uid, updated);
    } catch (e, stackTrace) {
      _log.warning('Could not save notification preferences', e, stackTrace);
      emit(state.copyWith(preferences: previous, hasError: true));
    }
  }

  Future<void> openSystemSettings() => _service.openSystemSettings();
}
