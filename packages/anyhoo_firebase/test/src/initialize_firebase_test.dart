import 'package:anyhoo_core/models/arguments.dart';
import 'package:anyhoo_firebase/anyhoo_firebase.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const options = FirebaseOptions(apiKey: 'key', appId: 'app', messagingSenderId: 'sender', projectId: 'real-project');

  group('standardEmulatorConfig', () {
    test('uses the given ports and turns every service on', () {
      final config = standardEmulatorConfig(
        arguments: const Arguments(useFirebaseEmulator: true),
        authPort: 1,
        firestorePort: 2,
        storagePort: 3,
      );
      expect(config.authPort, 1);
      expect(config.firestorePort, 2);
      expect(config.storagePort, 3);
      expect(config.useFirebaseAuth, isTrue);
      expect(config.useFirebaseFirestore, isTrue);
      expect(config.useFirebaseStorage, isTrue);
      expect(config.overrideUseFirebaseEmulator, isTrue);
    });

    test('follows the emulator flag in Arguments', () {
      final config = standardEmulatorConfig(
        arguments: const Arguments(useFirebaseEmulator: false),
        authPort: 1,
        firestorePort: 2,
        storagePort: 3,
      );
      expect(config.overrideUseFirebaseEmulator, isFalse);
    });

    test('defaults to localhost and no emulator project id', () {
      final config = standardEmulatorConfig(
        arguments: const Arguments(useFirebaseEmulator: true),
        authPort: 1,
        firestorePort: 2,
        storagePort: 3,
      );
      expect(config.hostIp, 'localhost');
      expect(config.emulatorProjectId, isNull);
    });

    test('takes host and project id from the arguments of the call', () {
      final config = standardEmulatorConfig(
        arguments: const Arguments(useFirebaseEmulator: true),
        authPort: 1,
        firestorePort: 2,
        storagePort: 3,
        hostIp: '10.0.2.2',
        emulatorProjectId: 'demo-app',
      );
      expect(config.hostIp, '10.0.2.2');
      expect(config.emulatorProjectId, 'demo-app');
    });

    test('an empty project id means none', () {
      final config = standardEmulatorConfig(
        arguments: const Arguments(useFirebaseEmulator: true),
        authPort: 1,
        firestorePort: 2,
        storagePort: 3,
        emulatorProjectId: '',
      );
      expect(config.emulatorProjectId, isNull);
    });
  });

  test('initializeFirebase starts nothing with fake data', () async {
    final initializer = await initializeFirebase(
      arguments: const Arguments(useFakeData: true),
      options: options,
      authPort: 1,
      firestorePort: 2,
      storagePort: 3,
    );
    expect(() => initializer.getAuth(), throwsException);
  });
}
