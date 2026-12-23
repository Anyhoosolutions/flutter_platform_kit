import 'package:anyhoo_firebase/anyhoo_firebase.dart';
import 'package:anyhoo_notifications/anyhoo_notifications.dart';
import 'package:anyhoo_notifications_models/anyhoo_notifications_models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MockFirestoreService extends Mock implements FirestoreService {}

void main() {
  group('InstallIdStore', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('creates a uuid once and keeps it', () async {
      final store = InstallIdStore();
      final first = await store.getOrCreate();
      expect(
        first,
        matches(
          RegExp(
            r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
          ),
        ),
      );
      expect(await InstallIdStore().getOrCreate(), first);
    });

    test('different installs get different ids', () async {
      final a = await InstallIdStore().getOrCreate();
      SharedPreferences.setMockInitialValues({});
      final b = await InstallIdStore().getOrCreate();
      expect(a, isNot(b));
    });
  });

  group('NotificationPermissionStatus', () {
    test('only granted and provisional can receive', () {
      expect(NotificationPermissionStatus.granted.canReceive, isTrue);
      expect(NotificationPermissionStatus.provisional.canReceive, isTrue);
      expect(NotificationPermissionStatus.denied.canReceive, isFalse);
      expect(NotificationPermissionStatus.unknown.canReceive, isFalse);
    });
  });

  group('FakeNotificationService', () {
    test('requestPermission grants or denies once, never twice', () async {
      final granted = FakeNotificationService();
      expect(
        await granted.requestPermission(),
        NotificationPermissionStatus.granted,
      );

      final denied = FakeNotificationService(grantOnRequest: false);
      expect(
        await denied.requestPermission(),
        NotificationPermissionStatus.denied,
      );
      denied.grantOnRequest = true;
      expect(
        await denied.requestPermission(),
        NotificationPermissionStatus.denied,
      );
    });

    test('no token without permission', () async {
      expect(await FakeNotificationService().getToken(), isNull);
    });
  });

  group('FirestoreDeviceRegistrationRepository', () {
    late _MockFirestoreService firestore;
    late FirestoreDeviceRegistrationRepository repository;
    final registration = DeviceRegistration(
      installId: 'i1',
      token: 't',
      platform: DevicePlatform.ios,
      appVersion: '1',
      locale: 'en',
      createdAt: DateTime.utc(2026, 1, 1),
      lastSeenAt: DateTime.utc(2026, 1, 1),
    );

    setUp(() {
      firestore = _MockFirestoreService();
      repository = FirestoreDeviceRegistrationRepository(
        firestoreService: firestore,
      );
    });

    test('save writes users/{uid}/devices/{installId}', () async {
      when(
        () => firestore.addDocument(
          path: any(named: 'path'),
          data: any(named: 'data'),
          docId: any(named: 'docId'),
        ),
      ).thenAnswer((_) async => 'i1');

      await repository.save('u1', registration);

      final captured = verify(
        () => firestore.addDocument(
          path: captureAny(named: 'path'),
          data: captureAny(named: 'data'),
          docId: captureAny(named: 'docId'),
        ),
      ).captured;
      expect(captured[0], 'users/u1/devices');
      expect(captured[2], 'i1');
      expect(
        DeviceRegistration.fromJson(captured[1] as Map<String, dynamic>),
        registration,
      );
    });

    test('get reads the document and returns null when missing', () async {
      when(
        () => firestore.getDocument('users/u1/devices/i1'),
      ).thenAnswer((_) async => {'id': 'i1', ...registration.toJson()});
      when(
        () => firestore.getDocument('users/u1/devices/missing'),
      ).thenAnswer((_) async => null);

      expect(await repository.get('u1', 'i1'), registration);
      expect(await repository.get('u1', 'missing'), isNull);
    });

    test('delete removes the document', () async {
      when(
        () => firestore.deleteDocument(any(), any()),
      ).thenAnswer((_) async {});
      await repository.delete('u1', 'i1');
      verify(
        () => firestore.deleteDocument('users/u1/devices', 'i1'),
      ).called(1);
    });
  });
}
