import 'dart:convert';

import 'package:anyhoo_quota_functions/request_auth.dart';
import 'package:firebase_admin_sdk/firebase_admin_sdk.dart';
import 'package:shelf/shelf.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('requireFirebaseUid', () {
    late FirebaseApp app;

    setUpAll(() {
      try {
        app = FirebaseApp.getApp();
      } catch (_) {
        app = FirebaseApp.initializeApp(
          options: AppOptions(projectId: 'demo-test'),
        );
      }
    });

    test('returns null without Authorization header', () async {
      final request = Request('POST', Uri.parse('http://localhost/'));
      expect(
        await requireFirebaseUid(request, app, skipVerification: true),
        isNull,
      );
    });

    test('decodes uid from Bearer JWT when verification is skipped', () async {
      final token = _fakeJwt({'sub': 'user-123', 'aud': 'demo-test'});
      final request = Request(
        'POST',
        Uri.parse('http://localhost/'),
        headers: {'authorization': 'Bearer $token'},
      );

      expect(
        await requireFirebaseUid(request, app, skipVerification: true),
        'user-123',
      );
    });

    test('prefers uid claim over sub', () async {
      final token = _fakeJwt({'uid': 'preferred', 'sub': 'other'});
      final request = Request(
        'POST',
        Uri.parse('http://localhost/'),
        headers: {'authorization': 'Bearer $token'},
      );

      expect(
        await requireFirebaseUid(request, app, skipVerification: true),
        'preferred',
      );
    });
  });
}

String _fakeJwt(Map<String, Object?> payload) {
  String encode(Object value) {
    final raw = base64Url.encode(utf8.encode(jsonEncode(value)));
    return raw.replaceAll('=', '');
  }

  return '${encode({'alg': 'none', 'typ': 'JWT'})}.${encode(payload)}.';
}
