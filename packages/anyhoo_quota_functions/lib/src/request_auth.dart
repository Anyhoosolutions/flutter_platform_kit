import 'dart:convert';
import 'dart:io';

import 'package:firebase_admin_sdk/firebase_admin_sdk.dart';
import 'package:firebase_functions/logger.dart';
import 'package:shelf/shelf.dart';

/// Verifies a Firebase ID token from `Authorization: Bearer <token>`.
///
/// In the Functions emulator (`FUNCTIONS_EMULATOR=true`), the JWT is decoded
/// without cryptographic verification so local testing stays simple.
Future<String?> requireFirebaseUid(
  Request request,
  FirebaseApp adminApp, {
  bool? skipVerification,
}) async {
  final skip = skipVerification ?? isFunctionsEmulator();
  final authorization = request.headers['authorization'];
  if (authorization == null || authorization.isEmpty) {
    return null;
  }

  final match = RegExp(
    r'^Bearer\s+(.*)$',
    caseSensitive: false,
  ).firstMatch(authorization);
  if (match == null) {
    return null;
  }
  final idToken = match.group(1)!.trim();
  if (idToken.isEmpty) {
    return null;
  }

  try {
    if (skip) {
      final decoded = _unsafeDecodeIdToken(idToken);
      final uid =
          decoded['uid'] as String? ??
          decoded['sub'] as String? ??
          decoded['user_id'] as String? ??
          '';
      return uid.isEmpty ? null : uid;
    }

    final decoded = await adminApp.auth().verifyIdToken(idToken);
    return decoded.uid;
  } catch (e) {
    logger.warn('auth: id token verification failed', {'error': e.toString()});
    return null;
  }
}

bool isFunctionsEmulator() {
  final value = Platform.environment['FUNCTIONS_EMULATOR'];
  return value == 'true' || value == '1';
}

Map<String, dynamic> _unsafeDecodeIdToken(String token) {
  final parts = token.split('.');
  if (parts.length < 2) {
    throw FormatException('Invalid JWT');
  }
  final payload = parts[1].replaceAll('-', '+').replaceAll('_', '/');
  final normalized = switch (payload.length % 4) {
    2 => '$payload==',
    3 => '$payload=',
    _ => payload,
  };
  final decoded = utf8.decode(base64Decode(normalized));
  return jsonDecode(decoded) as Map<String, dynamic>;
}
