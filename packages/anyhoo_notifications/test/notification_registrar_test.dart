import 'dart:async';

import 'package:anyhoo_notifications/anyhoo_notifications.dart';
import 'package:anyhoo_notifications_models/anyhoo_notifications_models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late FakeNotificationService service;
  late InMemoryDeviceRegistrationRepository repository;
  late DateTime now;
  late String locale;
  late NotificationRegistrar registrar;

  Future<String> installId() => InstallIdStore().getOrCreate();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    service = FakeNotificationService(
      status: NotificationPermissionStatus.granted,
    );
    repository = InMemoryDeviceRegistrationRepository();
    now = DateTime.utc(2026, 1, 1, 12);
    locale = 'sv-SE';
    registrar = NotificationRegistrar(
      service: service,
      repository: repository,
      installIds: InstallIdStore(),
      appVersion: '1.0.0',
      platform: DevicePlatform.android,
      locale: () => locale,
      now: () => now,
    );
  });

  tearDown(() async {
    await registrar.dispose();
    await service.dispose();
  });

  group('start', () {
    test('writes a registration when permission is granted', () async {
      await registrar.start('u1');

      final saved = await repository.get('u1', await installId());
      expect(saved, isNotNull);
      expect(saved!.token, 'fake-token');
      expect(saved.platform, DevicePlatform.android);
      expect(saved.appVersion, '1.0.0');
      expect(saved.locale, 'sv-SE');
      expect(saved.createdAt, now);
      expect(saved.lastSeenAt, now);
      expect(saved.notificationsEnabled, isTrue);
    });

    test('does not write anything before permission is granted', () async {
      service.status = NotificationPermissionStatus.unknown;
      await registrar.start('u1');
      expect(repository.all, isEmpty);
    });

    test('never asks for permission by itself', () async {
      service.status = NotificationPermissionStatus.unknown;
      await registrar.start('u1');
      expect(service.requestCount, 0);
    });

    test('registers when permission is later granted', () async {
      service.status = NotificationPermissionStatus.unknown;
      await registrar.start('u1');
      await service.requestPermission();
      await registrar.syncRegistration();
      expect(repository.all, hasLength(1));
    });

    test('provisional permission counts', () async {
      service.status = NotificationPermissionStatus.provisional;
      await registrar.start('u1');
      expect(repository.all, hasLength(1));
    });

    test('a second start within a day does not write again', () async {
      await registrar.start('u1');
      final first = (await repository.get('u1', await installId()))!;

      now = now.add(const Duration(hours: 2));
      await registrar.start('u1');

      final second = (await repository.get('u1', await installId()))!;
      expect(second.lastSeenAt, first.lastSeenAt);
    });

    test('touches lastSeenAt after a day and keeps createdAt', () async {
      await registrar.start('u1');
      final created = now;

      now = now.add(const Duration(days: 1, minutes: 1));
      await registrar.start('u1');

      final saved = (await repository.get('u1', await installId()))!;
      expect(saved.lastSeenAt, now);
      expect(saved.createdAt, created);
    });

    test('writes again when the app version or locale changed', () async {
      await registrar.start('u1');
      locale = 'en-US';
      now = now.add(const Duration(minutes: 5));
      await registrar.start('u1');

      final saved = (await repository.get('u1', await installId()))!;
      expect(saved.locale, 'en-US');
      expect(saved.lastSeenAt, now);
    });

    test('uses one install id across starts', () async {
      await registrar.start('u1');
      await registrar.start('u1');
      expect(repository.all, hasLength(1));
    });
  });

  group('token refresh', () {
    test('updates the same document instead of adding another', () async {
      await registrar.start('u1');
      service.emitTokenRefresh('new-token');
      await Future<void>.delayed(Duration.zero);

      expect(repository.all, hasLength(1));
      final saved = (await repository.get('u1', await installId()))!;
      expect(saved.token, 'new-token');
    });
  });

  group('notificationsEnabled', () {
    test('stores the master toggle and keeps it on token refresh', () async {
      await registrar.start('u1');
      await registrar.setNotificationsEnabled(false);
      expect(
        (await repository.get('u1', await installId()))!.notificationsEnabled,
        isFalse,
      );

      service.emitTokenRefresh('newer-token');
      await Future<void>.delayed(Duration.zero);
      final saved = (await repository.get('u1', await installId()))!;
      expect(saved.token, 'newer-token');
      expect(saved.notificationsEnabled, isFalse);
    });
  });

  group('sign-out', () {
    test('unregister deletes this install and the token', () async {
      await registrar.start('u1');
      await registrar.unregister();

      expect(repository.all, isEmpty);
      expect(service.deleteTokenCount, 1);
      expect(registrar.uid, isNull);
    });

    test('unregister without a user does nothing', () async {
      await registrar.unregister();
      expect(service.deleteTokenCount, 0);
    });

    test('token refresh after unregister writes nothing', () async {
      await registrar.start('u1');
      await registrar.unregister();
      service.emitTokenRefresh('late-token');
      await Future<void>.delayed(Duration.zero);
      expect(repository.all, isEmpty);
    });

    test(
      'a different user never inherits the previous user\'s pushes',
      () async {
        await registrar.start('u1');
        await registrar.start('u2');

        final id = await installId();
        expect(await repository.get('u1', id), isNull);
        expect(await repository.get('u2', id), isNotNull);
      },
    );

    test(
      'bindToAuth registers on sign-in and unregisters on sign-out',
      () async {
        final auth = StreamController<String?>();
        registrar.bindToAuth(auth.stream);

        auth.add('u1');
        await Future<void>.delayed(const Duration(milliseconds: 10));
        expect(repository.all, hasLength(1));

        auth.add(null);
        await Future<void>.delayed(const Duration(milliseconds: 10));
        expect(repository.all, isEmpty);
        await auth.close();
      },
    );
  });

  group('failures', () {
    test('a failing repository does not throw out of start', () async {
      final failing = NotificationRegistrar(
        service: service,
        repository: _ThrowingRepository(),
        installIds: InstallIdStore(),
        appVersion: '1.0.0',
        platform: DevicePlatform.ios,
        locale: () => 'en',
      );
      await expectLater(failing.start('u1'), completes);
      await failing.dispose();
    });

    test(
      'unregister still deletes the token when the document delete fails',
      () async {
        final failing = NotificationRegistrar(
          service: service,
          repository: _ThrowingRepository(),
          installIds: InstallIdStore(),
          appVersion: '1.0.0',
          platform: DevicePlatform.ios,
          locale: () => 'en',
        );
        await failing.start('u1');
        await failing.unregister();
        expect(service.deleteTokenCount, 1);
        await failing.dispose();
      },
    );
  });
}

class _ThrowingRepository implements DeviceRegistrationRepository {
  @override
  Future<DeviceRegistration?> get(String uid, String installId) async =>
      throw Exception('offline');

  @override
  Future<void> save(String uid, DeviceRegistration registration) async =>
      throw Exception('offline');

  @override
  Future<void> delete(String uid, String installId) async =>
      throw Exception('offline');
}
