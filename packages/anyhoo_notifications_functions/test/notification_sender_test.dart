import 'package:anyhoo_functions_core/anyhoo_functions_core.dart';
import 'package:anyhoo_notifications_functions/anyhoo_notifications_functions.dart';
import 'package:anyhoo_notifications_models/anyhoo_notifications_models.dart';
import 'package:flutter_test/flutter_test.dart';

const _training = NotificationCategory(
  id: 'training_published',
  channelId: 'trainings',
);
const _reminder = NotificationCategory(id: 'reminders', defaultEnabled: false);
const _message = NotificationPayload(
  type: 'training_published',
  data: {'trainingId': 't1'},
  title: 'New training',
  body: 'Tuesday 18:00',
);

class _FakeFcm implements FcmClient {
  /// Token to the failure FCM reports for it. Anything else succeeds.
  final Map<String, FcmFailure> failures = {};
  final List<List<FcmMessage>> batches = [];

  List<FcmMessage> get all => [for (final b in batches) ...b];

  @override
  Future<List<FcmSendResult>> sendEach(List<FcmMessage> messages) async {
    batches.add(messages);
    return [
      for (final m in messages)
        if (failures[m.token] case final failure?)
          FcmSendResult.failure(failure)
        else
          const FcmSendResult.success(),
    ];
  }
}

void main() {
  late InMemoryDocumentStore store;
  late _FakeFcm fcm;
  late DateTime now;
  late NotificationSender sender;

  void addDevice(
    String uid,
    String installId, {
    String? token,
    bool enabled = true,
    DateTime? lastSeenAt,
  }) {
    final device = DeviceRegistration(
      installId: installId,
      token: token ?? 'token-$installId',
      platform: DevicePlatform.android,
      appVersion: '1.0.0',
      locale: 'en',
      createdAt: DateTime.utc(2026, 1, 1),
      lastSeenAt: lastSeenAt ?? now,
      notificationsEnabled: enabled,
    );
    store.documents[devicePath(uid, installId)] = device.toJson();
  }

  bool exists(String uid, String installId) =>
      store.documents.containsKey(devicePath(uid, installId));

  setUp(() {
    store = InMemoryDocumentStore();
    fcm = _FakeFcm();
    now = DateTime.utc(2026, 6, 1);
    sender = NotificationSender(
      store: store,
      devices: InMemoryDeviceRegistrationStore(store),
      fcm: fcm,
      now: () => now,
    );
  });

  group('sendToUser', () {
    test('sends to every device of the user and to nobody else', () async {
      addDevice('u1', 'a');
      addDevice('u1', 'b');
      addDevice('u2', 'c');

      final summary = await sender.sendToUser(
        'u1',
        _message,
        category: _training,
      );

      expect(summary.sent, 2);
      expect(
        fcm.all.map((m) => m.token),
        unorderedEquals(['token-a', 'token-b']),
      );
    });

    test('puts the payload, text and channel on the message', () async {
      addDevice('u1', 'a');
      await sender.sendToUser('u1', _message, category: _training);

      final sent = fcm.all.single;
      expect(sent.data['type'], 'training_published');
      expect(sent.data['trainingId'], 't1');
      expect(sent.title, 'New training');
      expect(sent.body, 'Tuesday 18:00');
      expect(sent.channelId, 'trainings');
    });

    test('a category the user turned off is not sent', () async {
      addDevice('u1', 'a');
      store.documents[notificationPreferencesPath(
        'u1',
      )] = const NotificationPreferences(
        categories: {'training_published': false},
      ).toJson();

      final summary = await sender.sendToUser(
        'u1',
        _message,
        category: _training,
      );

      expect(summary.skipped, SendSkipReason.categoryOff);
      expect(fcm.all, isEmpty);
    });

    test(
      'a category that is off by default is not sent until the user turns it on',
      () async {
        addDevice('u1', 'a');
        expect(
          (await sender.sendToUser(
            'u1',
            _message,
            category: _reminder,
          )).skipped,
          SendSkipReason.categoryOff,
        );

        store.documents[notificationPreferencesPath(
          'u1',
        )] = const NotificationPreferences(
          categories: {'reminders': true},
        ).toJson();
        expect(
          (await sender.sendToUser('u1', _message, category: _reminder)).sent,
          1,
        );
      },
    );

    test('the choice for one category does not affect another', () async {
      addDevice('u1', 'a');
      store.documents[notificationPreferencesPath(
        'u1',
      )] = const NotificationPreferences(
        categories: {'reminders': false},
      ).toJson();
      expect(
        (await sender.sendToUser('u1', _message, category: _training)).sent,
        1,
      );
    });

    test('a device switched off with the master toggle is skipped', () async {
      addDevice('u1', 'on');
      addDevice('u1', 'off', enabled: false);

      await sender.sendToUser('u1', _message, category: _training);

      expect(fcm.all.map((m) => m.token), ['token-on']);
    });

    test('no devices is reported, not an error', () async {
      final summary = await sender.sendToUser(
        'nobody',
        _message,
        category: _training,
      );
      expect(summary.skipped, SendSkipReason.noDevices);
      expect(fcm.batches, isEmpty);
    });

    test('two registrations with the same token get one push', () async {
      addDevice('u1', 'a', token: 'same');
      addDevice('u1', 'b', token: 'same');
      await sender.sendToUser('u1', _message, category: _training);
      expect(fcm.all, hasLength(1));
    });
  });

  group('dead tokens', () {
    test('an unregistered token removes that registration only', () async {
      addDevice('u1', 'dead');
      addDevice('u1', 'alive');
      fcm.failures['token-dead'] = FcmFailure.unregistered;

      final summary = await sender.sendToUser(
        'u1',
        _message,
        category: _training,
      );

      expect(summary.sent, 1);
      expect(summary.removed, 1);
      expect(exists('u1', 'dead'), isFalse);
      expect(exists('u1', 'alive'), isTrue);
    });

    test('an invalid token removes the registration', () async {
      addDevice('u1', 'bad');
      fcm.failures['token-bad'] = FcmFailure.invalidToken;
      await sender.sendToUser('u1', _message, category: _training);
      expect(exists('u1', 'bad'), isFalse);
    });

    test('another failure keeps the registration', () async {
      addDevice('u1', 'a');
      fcm.failures['token-a'] = FcmFailure.other;

      final summary = await sender.sendToUser(
        'u1',
        _message,
        category: _training,
      );

      expect(summary.failed, 1);
      expect(summary.removed, 0);
      expect(exists('u1', 'a'), isTrue);
    });
  });

  group('batching', () {
    test('sends at most 500 messages per call', () async {
      for (var i = 0; i < 1201; i++) {
        addDevice('u1', 'd$i');
      }

      final summary = await sender.sendToUser(
        'u1',
        _message,
        category: _training,
      );

      expect(summary.sent, 1201);
      expect(fcm.batches.map((b) => b.length), [500, 500, 201]);
    });

    test('removes dead tokens in later batches too', () async {
      for (var i = 0; i < 501; i++) {
        addDevice('u1', 'd$i');
      }
      fcm.failures['token-d500'] = FcmFailure.unregistered;

      final summary = await sender.sendToUser(
        'u1',
        _message,
        category: _training,
      );

      expect(summary.removed, 1);
      expect(exists('u1', 'd500'), isFalse);
    });
  });

  group('sendToUsers', () {
    test('sums the result and respects each user\'s choice', () async {
      addDevice('u1', 'a');
      addDevice('u2', 'b');
      addDevice('u3', 'c');
      store.documents[notificationPreferencesPath(
        'u2',
      )] = const NotificationPreferences(
        categories: {'training_published': false},
      ).toJson();

      final summary = await sender.sendToUsers(
        ['u1', 'u2', 'u3', 'u1'],
        _message,
        category: _training,
      );

      expect(summary.sent, 2);
      expect(
        fcm.all.map((m) => m.token),
        unorderedEquals(['token-a', 'token-c']),
      );
    });
  });

  group('pruneStaleDevices', () {
    test('removes registrations not seen for 60 days, for any user', () async {
      addDevice(
        'u1',
        'old',
        lastSeenAt: now.subtract(const Duration(days: 61)),
      );
      addDevice(
        'u2',
        'old',
        lastSeenAt: now.subtract(const Duration(days: 90)),
      );
      addDevice(
        'u1',
        'recent',
        lastSeenAt: now.subtract(const Duration(days: 59)),
      );

      final removed = await sender.pruneStaleDevices();

      expect(removed, 2);
      expect(exists('u1', 'old'), isFalse);
      expect(exists('u2', 'old'), isFalse);
      expect(exists('u1', 'recent'), isTrue);
    });

    test('maxAge can be changed', () async {
      addDevice('u1', 'a', lastSeenAt: now.subtract(const Duration(days: 10)));
      expect(
        await sender.pruneStaleDevices(maxAge: const Duration(days: 7)),
        1,
      );
    });

    test('leaves other documents alone', () async {
      store.documents[notificationPreferencesPath('u1')] =
          const NotificationPreferences().toJson();
      store.documents['users/u1'] = {'name': 'x'};
      await sender.pruneStaleDevices();
      expect(store.documents, hasLength(2));
    });
  });
}
