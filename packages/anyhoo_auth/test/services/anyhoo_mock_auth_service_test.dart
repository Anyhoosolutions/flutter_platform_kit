import 'package:anyhoo_auth/services/anyhoo_auth_exception.dart';
import 'package:anyhoo_auth/services/anyhoo_mock_auth_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AnyhooMockAuthService linking', () {
    late AnyhooMockAuthService service;

    setUp(() {
      service = AnyhooMockAuthService(loginDelay: Duration.zero);
    });

    tearDown(() => service.dispose());

    test('linking upgrades a guest and keeps the uid', () async {
      await service.loginWithAnonymous();
      final guestId = service.currentUser!['id'];

      await service.linkWithGoogle();

      final user = service.currentUser!;
      expect(user['id'], guestId);
      expect(user['isAnonymous'], false);
      expect(user['providerIds'], ['google.com']);
    });

    test('linking an email sets it on the user', () async {
      await service.loginWithAnonymous();

      await service.linkWithEmailAndPassword('me@example.com', 'secret1');

      expect(service.currentUser!['email'], 'me@example.com');
      expect(service.currentUser!['providerIds'], ['password']);
    });

    test('a weak password is rejected and the user stays a guest', () async {
      await service.loginWithAnonymous();

      await expectLater(
        service.linkWithEmailAndPassword('me@example.com', '123'),
        throwsA(isA<AnyhooAuthException>().having((e) => e.code, 'code', 'weak-password')),
      );
      expect(service.currentUser!['isAnonymous'], true);
    });

    test('linking without a user throws no-user', () async {
      await expectLater(
        service.linkWithApple(),
        throwsA(isA<AnyhooAuthException>().having((e) => e.code, 'code', 'no-user')),
      );
    });
  });

  group('AnyhooMockAuthService createUserWithEmailAndPassword', () {
    late AnyhooMockAuthService service;

    setUp(() {
      service = AnyhooMockAuthService(loginDelay: Duration.zero);
    });

    test('creates and signs in a password user', () async {
      await service.createUserWithEmailAndPassword('new@example.com', 'secret1');

      expect(service.currentUser!['email'], 'new@example.com');
      expect(service.currentUser!['providerIds'], ['password']);
      expect(service.currentUser!['isAnonymous'], false);
    });

    test('emits the new user on the auth state stream', () async {
      final emitted = expectLater(
        service.authStateChanges,
        emitsThrough(isA<Map<String, dynamic>>().having((u) => u['email'], 'email', 'new@example.com')),
      );

      await service.createUserWithEmailAndPassword('new@example.com', 'secret1');
      await emitted;
    });

    test('a weak password is rejected', () async {
      await expectLater(
        service.createUserWithEmailAndPassword('new@example.com', '123'),
        throwsA(isA<AnyhooAuthException>().having((e) => e.code, 'code', 'weak-password')),
      );
      expect(service.currentUser, isNull);
    });

    test('an invalid email is rejected', () async {
      await expectLater(
        service.createUserWithEmailAndPassword('not-an-email', 'secret1'),
        throwsA(isA<AnyhooAuthException>().having((e) => e.code, 'code', 'invalid-email')),
      );
    });

    test('the same email cannot be registered twice', () async {
      await service.createUserWithEmailAndPassword('new@example.com', 'secret1');

      await expectLater(
        service.createUserWithEmailAndPassword('NEW@example.com', 'secret1'),
        throwsA(isA<AnyhooAuthException>().having((e) => e.code, 'code', AnyhooAuthException.emailAlreadyInUse)),
      );
    });
  });

  group('AnyhooMockAuthService sendPasswordResetEmail', () {
    late AnyhooMockAuthService service;

    setUp(() {
      service = AnyhooMockAuthService(loginDelay: Duration.zero);
    });

    test('records the address', () async {
      await service.sendPasswordResetEmail('me@example.com');

      expect(service.passwordResetEmailsSent, ['me@example.com']);
    });

    test('rejects an invalid email', () async {
      await expectLater(
        service.sendPasswordResetEmail('nope'),
        throwsA(isA<AnyhooAuthException>().having((e) => e.code, 'code', 'invalid-email')),
      );
      expect(service.passwordResetEmailsSent, isEmpty);
    });
  });
}
