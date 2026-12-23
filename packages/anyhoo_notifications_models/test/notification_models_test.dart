import 'package:anyhoo_notifications_models/anyhoo_notifications_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('DeviceRegistration', () {
    final registration = DeviceRegistration(
      installId: 'install-1',
      token: 'token-1',
      platform: DevicePlatform.ios,
      appVersion: '1.2.3',
      locale: 'sv-SE',
      createdAt: DateTime.utc(2026, 1, 1),
      lastSeenAt: DateTime.utc(2026, 1, 2),
    );

    test('round-trips through json', () {
      expect(DeviceRegistration.fromJson(registration.toJson()), registration);
    });

    test('notificationsEnabled defaults to true', () {
      expect(registration.notificationsEnabled, isTrue);
      final json = registration.toJson()..remove('notificationsEnabled');
      expect(DeviceRegistration.fromJson(json).notificationsEnabled, isTrue);
    });

    test('reads timestamps from ISO strings and epoch millis', () {
      final json = registration.toJson()
        ..['createdAt'] = '2026-01-01T00:00:00.000Z'
        ..['lastSeenAt'] = DateTime.utc(2026, 1, 2).millisecondsSinceEpoch;
      final parsed = DeviceRegistration.fromJson(json);
      expect(parsed.createdAt.toUtc(), DateTime.utc(2026, 1, 1));
      expect(parsed.lastSeenAt.toUtc(), DateTime.utc(2026, 1, 2));
    });
  });

  group('NotificationCategory', () {
    test('defaults to enabled with no channel', () {
      final category = NotificationCategory.fromJson({'id': 'a'});
      expect(category.defaultEnabled, isTrue);
      expect(category.channelId, isNull);
    });
  });

  group('NotificationPreferences', () {
    const on = NotificationCategory(id: 'on');
    const off = NotificationCategory(id: 'off', defaultEnabled: false);

    test('a category with no choice uses its default', () {
      const prefs = NotificationPreferences();
      expect(prefs.isEnabled(on), isTrue);
      expect(prefs.isEnabled(off), isFalse);
    });

    test('an explicit choice wins over the default', () {
      final prefs = const NotificationPreferences()
          .setEnabled('on', false)
          .setEnabled('off', true);
      expect(prefs.isEnabled(on), isFalse);
      expect(prefs.isEnabled(off), isTrue);
    });

    test('setEnabled keeps other choices', () {
      final prefs = const NotificationPreferences(
        categories: {'a': true},
      ).setEnabled('b', false);
      expect(prefs.categories, {'a': true, 'b': false});
    });

    test('round-trips through json and an empty document is valid', () {
      final prefs = const NotificationPreferences().setEnabled('a', false);
      expect(NotificationPreferences.fromJson(prefs.toJson()), prefs);
      expect(
        NotificationPreferences.fromJson(<String, dynamic>{}).categories,
        isEmpty,
      );
    });
  });

  group('NotificationPayload', () {
    test('parses type, text and the remaining data', () {
      final payload = NotificationPayload.fromRemoteMessageData({
        'type': 'training_published',
        'title': 'New training',
        'body': 'Tuesday 18:00',
        'trainingId': 't1',
        'count': 3,
        'ignored': null,
      });
      expect(payload, isNotNull);
      expect(payload!.type, 'training_published');
      expect(payload.title, 'New training');
      expect(payload.body, 'Tuesday 18:00');
      expect(payload.data, {'trainingId': 't1', 'count': '3'});
    });

    test('returns null without a usable type', () {
      expect(NotificationPayload.fromRemoteMessageData({}), isNull);
      expect(NotificationPayload.fromRemoteMessageData({'type': ''}), isNull);
      expect(NotificationPayload.fromRemoteMessageData({'type': null}), isNull);
    });

    test('toRemoteMessageData is the inverse of parsing', () {
      const payload = NotificationPayload(
        type: 'a',
        data: {'k': 'v'},
        title: 't',
        body: 'b',
      );
      expect(
        NotificationPayload.fromRemoteMessageData(
          payload.toRemoteMessageData(),
        ),
        payload,
      );
    });

    test('optional text is left out of the message data when absent', () {
      const payload = NotificationPayload(type: 'a');
      expect(payload.toRemoteMessageData(), {'type': 'a'});
    });
  });

  group('paths', () {
    test('devices', () {
      expect(devicesCollectionPath('u1'), 'users/u1/devices');
      expect(devicePath('u1', 'i1'), 'users/u1/devices/i1');
    });

    test('preferences', () {
      expect(
        notificationPreferencesPath('u1'),
        'users/u1/settings/notifications',
      );
    });
  });
}
