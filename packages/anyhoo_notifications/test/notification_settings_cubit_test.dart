import 'package:anyhoo_notifications/anyhoo_notifications.dart';
import 'package:anyhoo_notifications_models/anyhoo_notifications_models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _trainings = NotificationCategory(id: 'training_published');
const _reminders = NotificationCategory(id: 'reminders', defaultEnabled: false);

void main() {
  late FakeNotificationService service;
  late InMemoryDeviceRegistrationRepository devices;
  late InMemoryNotificationPreferencesRepository preferences;
  late NotificationRegistrar registrar;
  late NotificationSettingsCubit cubit;

  Future<DeviceRegistration?> stored() async =>
      devices.get('u1', await InstallIdStore().getOrCreate());

  Future<void> build(FakeNotificationService fake) async {
    service = fake;
    devices = InMemoryDeviceRegistrationRepository();
    preferences = InMemoryNotificationPreferencesRepository();
    registrar = NotificationRegistrar(
      service: service,
      repository: devices,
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
    await registrar.start('u1');
    await cubit.load('u1');
  }

  setUp(() => SharedPreferences.setMockInitialValues({}));

  tearDown(() async {
    await cubit.close();
    await registrar.dispose();
    await service.dispose();
  });

  group('load', () {
    test('reads permission, preferences and the device toggle', () async {
      await build(
        FakeNotificationService(status: NotificationPermissionStatus.granted),
      );
      await preferences.save(
        'u1',
        const NotificationPreferences(
          categories: {'training_published': false},
        ),
      );
      await cubit.load('u1');

      expect(cubit.state.isLoading, isFalse);
      expect(cubit.state.masterEnabled, isTrue);
      expect(cubit.state.preferences.isEnabled(_trainings), isFalse);
      expect(cubit.state.preferences.isEnabled(_reminders), isFalse);
    });

    test('master is off when permission has not been granted', () async {
      await build(FakeNotificationService());
      expect(cubit.state.masterEnabled, isFalse);
      expect(cubit.state.needsSystemSettings, isFalse);
    });
  });

  group('master toggle', () {
    test('turning on asks for permission once and registers', () async {
      await build(FakeNotificationService());
      await cubit.setMasterEnabled(true);

      expect(service.requestCount, 1);
      expect(cubit.state.status, NotificationPermissionStatus.granted);
      expect(cubit.state.masterEnabled, isTrue);
      expect((await stored())?.notificationsEnabled, isTrue);
    });

    test('a refusal asks for system settings and registers nothing', () async {
      await build(FakeNotificationService(grantOnRequest: false));
      await cubit.setMasterEnabled(true);

      expect(cubit.state.needsSystemSettings, isTrue);
      expect(cubit.state.masterEnabled, isFalse);
      expect(await stored(), isNull);
    });

    test('does not ask again once permission was refused', () async {
      await build(
        FakeNotificationService(status: NotificationPermissionStatus.denied),
      );
      await cubit.setMasterEnabled(true);
      expect(service.requestCount, 0);
      expect(cubit.state.needsSystemSettings, isTrue);
    });

    test('turning off keeps the permission and stores the choice', () async {
      await build(
        FakeNotificationService(status: NotificationPermissionStatus.granted),
      );
      await cubit.setMasterEnabled(false);

      expect(cubit.state.masterEnabled, isFalse);
      expect(cubit.state.status, NotificationPermissionStatus.granted);
      expect((await stored())?.notificationsEnabled, isFalse);
    });
  });

  group('categories', () {
    test('saves the choice and keeps the others', () async {
      await build(
        FakeNotificationService(status: NotificationPermissionStatus.granted),
      );
      await cubit.setCategoryEnabled('reminders', true);
      await cubit.setCategoryEnabled('training_published', false);

      final saved = await preferences.get('u1');
      expect(saved.isEnabled(_reminders), isTrue);
      expect(saved.isEnabled(_trainings), isFalse);
    });

    test('rolls back and reports an error when saving fails', () async {
      await build(
        FakeNotificationService(status: NotificationPermissionStatus.granted),
      );
      final failing = NotificationSettingsCubit(
        service: service,
        registrar: registrar,
        preferences: _FailingPreferences(),
        categories: const [_trainings],
      );
      addTearDown(failing.close);
      await failing.load('u1').catchError((_) {});
      await failing.setCategoryEnabled('training_published', false);

      expect(failing.state.hasError, isTrue);
      expect(failing.state.preferences.isEnabled(_trainings), isTrue);
    });
  });

  group('permission changes in system settings', () {
    test('refreshPermission picks up a grant and registers', () async {
      await build(
        FakeNotificationService(status: NotificationPermissionStatus.denied),
      );
      expect(await stored(), isNull);

      service.status = NotificationPermissionStatus.granted;
      await cubit.refreshPermission();

      expect(cubit.state.masterEnabled, isTrue);
      expect(await stored(), isNotNull);
    });

    test('openSystemSettings goes to the service', () async {
      await build(FakeNotificationService());
      await cubit.openSystemSettings();
      expect(service.openSettingsCount, 1);
    });
  });
}

class _FailingPreferences implements NotificationPreferencesRepository {
  @override
  Future<NotificationPreferences> get(String uid) async =>
      const NotificationPreferences();

  @override
  Future<void> save(String uid, NotificationPreferences preferences) async =>
      throw Exception('offline');
}
