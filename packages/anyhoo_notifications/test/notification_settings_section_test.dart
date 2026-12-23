import 'package:anyhoo_design_system/anyhoo_design_system.dart';
import 'package:anyhoo_notifications/anyhoo_notifications.dart';
import 'package:anyhoo_notifications_models/anyhoo_notifications_models.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _trainings = NotificationCategory(id: 'training_published');
const _reminders = NotificationCategory(id: 'reminders', defaultEnabled: false);

const _strings = NotificationSettingsStrings(
  title: 'Notifications',
  masterLabel: 'Push notifications',
  categoriesHeading: 'Notify me about',
  deniedMessage: 'Notifications are blocked',
  openSystemSettings: 'Open settings',
  errorMessage: 'Could not save',
);

void main() {
  late FakeNotificationService service;
  late InMemoryNotificationPreferencesRepository preferences;
  late NotificationRegistrar registrar;
  late NotificationSettingsCubit cubit;

  Future<void> pump(WidgetTester tester, FakeNotificationService fake) async {
    SharedPreferences.setMockInitialValues({});
    service = fake;
    preferences = InMemoryNotificationPreferencesRepository();
    registrar = NotificationRegistrar(
      service: service,
      repository: InMemoryDeviceRegistrationRepository(),
      installIds: InstallIdStore(),
      appVersion: '1.0.0',
      platform: DevicePlatform.android,
      locale: () => 'en',
    );
    cubit = NotificationSettingsCubit(
      service: service,
      registrar: registrar,
      preferences: preferences,
      categories: const [_trainings, _reminders],
    );
    addTearDown(() async {
      await cubit.close();
      await registrar.dispose();
      await service.dispose();
    });
    await tester.runAsync(() async {
      await registrar.start('u1');
      await cubit.load('u1');
    });

    await tester.pumpWidget(
      MaterialApp(
        theme: AnyhooTheme.light(),
        home: Scaffold(
          body: SingleChildScrollView(
            child: BlocProvider.value(
              value: cubit,
              child: NotificationSettingsSection(
                strings: _strings,
                categoryLabel: (c) =>
                    c.id == 'reminders' ? 'Reminders' : 'New trainings',
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('shows a switch per category when pushes are on', (tester) async {
    await pump(
      tester,
      FakeNotificationService(status: NotificationPermissionStatus.granted),
    );

    expect(find.text('Push notifications'), findsOneWidget);
    expect(find.text('New trainings'), findsOneWidget);
    expect(find.text('Reminders'), findsOneWidget);
    expect(find.text('Open settings'), findsNothing);
  });

  testWidgets('hides the categories while pushes are off', (tester) async {
    await pump(tester, FakeNotificationService());

    expect(find.text('Push notifications'), findsOneWidget);
    expect(find.text('New trainings'), findsNothing);
  });

  testWidgets('tapping a category saves the choice', (tester) async {
    await pump(
      tester,
      FakeNotificationService(status: NotificationPermissionStatus.granted),
    );

    await tester.tap(
      find.descendant(
        of: find.byKey(const Key('notificationsCategory_reminders')),
        matching: find.byType(GestureDetector),
      ),
    );
    await tester.pump();
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));

    expect((await preferences.get('u1')).isEnabled(_reminders), isTrue);
  });

  testWidgets('a refused permission shows the way to system settings', (
    tester,
  ) async {
    await pump(
      tester,
      FakeNotificationService(status: NotificationPermissionStatus.denied),
    );

    expect(find.text('Notifications are blocked'), findsOneWidget);
    await tester.tap(find.text('Open settings'));
    await tester.pump();
    expect(service.openSettingsCount, 1);
  });
}
