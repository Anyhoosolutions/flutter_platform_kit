import 'dart:convert';

import 'package:anyhoo_functions_core/anyhoo_functions_core.dart';
import 'package:anyhoo_notifications_functions/anyhoo_notifications_functions.dart';
import 'package:anyhoo_notifications_models/anyhoo_notifications_models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shelf/shelf.dart';

class _NoFcm implements FcmClient {
  @override
  Future<List<FcmSendResult>> sendEach(List<FcmMessage> messages) => throw StateError('nothing is sent');
}

void main() {
  test('prunes stale devices and answers with the number removed', () async {
    final now = DateTime.utc(2026, 1, 1);
    final store = InMemoryDocumentStore();
    store.documents[devicePath('u1', 'old')] = DeviceRegistration(
      installId: 'old',
      token: 't',
      platform: DevicePlatform.android,
      appVersion: '1.0.0',
      locale: 'en-US',
      createdAt: now,
      lastSeenAt: now.subtract(const Duration(days: 61)),
    ).toJson();
    final handler = pruneStaleDevicesHandler(
      sender: () => NotificationSender(
        store: store,
        devices: InMemoryDeviceRegistrationStore(store),
        fcm: _NoFcm(),
        now: () => now,
      ),
    );

    final response = await handler(Request('POST', Uri.parse('http://localhost/pruneStaleDevices')));

    expect(response.statusCode, 200);
    expect(response.headers['content-type'], 'application/json');
    expect(jsonDecode(await response.readAsString()), {'removed': 1});
    expect(store.documents, isEmpty);
  });
}
