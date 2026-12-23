import 'package:anyhoo_notifications/anyhoo_notifications.dart';
import 'package:anyhoo_notifications_models/anyhoo_notifications_models.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:widgetbook/widgetbook.dart';
import 'package:widgetbook_annotation/widgetbook_annotation.dart' as widgetbook;
import 'package:widgetbook_workspace/helpers/wrap_in_mocks_helper.dart';

const _categories = [
  NotificationCategory(id: 'training_published'),
  NotificationCategory(id: 'reminders', defaultEnabled: false),
];

@widgetbook.UseCase(
  name: 'NotificationSettingsSection',
  type: NotificationSettingsSection,
  path: 'anyhoo_notifications',
)
Widget build(BuildContext context) {
  final status = context.knobs.object.dropdown<NotificationPermissionStatus>(
    label: 'Permission',
    options: NotificationPermissionStatus.values,
    initialOption: NotificationPermissionStatus.granted,
    labelBuilder: (value) => value.name,
  );

  // A new story state per knob value, since the cubit loads once.
  return WrapInMocksHelper().wrapInMocks(
    context,
    _Story(key: ValueKey(status), status: status),
  );
}

class _Story extends StatefulWidget {
  const _Story({super.key, required this.status});

  final NotificationPermissionStatus status;

  @override
  State<_Story> createState() => _StoryState();
}

class _StoryState extends State<_Story> {
  late final FakeNotificationService _service;
  late final NotificationSettingsCubit _cubit;

  @override
  void initState() {
    super.initState();
    _service = FakeNotificationService(status: widget.status);
    _cubit = NotificationSettingsCubit(
      service: _service,
      registrar: NotificationRegistrar(
        service: _service,
        repository: InMemoryDeviceRegistrationRepository(),
        installIds: InstallIdStore(),
        appVersion: '1.0.0',
        platform: DevicePlatform.android,
        locale: () => 'en',
      ),
      preferences: InMemoryNotificationPreferencesRepository(),
      categories: _categories,
    )..load('story-user');
  }

  @override
  void dispose() {
    _cubit.close();
    _service.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: BlocProvider.value(
        value: _cubit,
        child: NotificationSettingsSection(
          strings: const NotificationSettingsStrings(
            title: 'Notifications',
            masterLabel: 'Push notifications',
            categoriesHeading: 'Notify me about',
            deniedMessage:
                'Notifications are turned off for this app in the system settings.',
            openSystemSettings: 'Open settings',
            errorMessage: 'Could not save your choice',
          ),
          categoryLabel: (category) =>
              category.id == 'reminders' ? 'Reminders' : 'New trainings',
        ),
      ),
    );
  }
}
