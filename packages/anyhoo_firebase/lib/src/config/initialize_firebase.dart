import 'package:anyhoo_core/models/arguments.dart';
import 'package:anyhoo_firebase/src/config/emulator_config.dart';
import 'package:anyhoo_firebase/src/config/firebase_initializer.dart';
import 'package:firebase_core/firebase_core.dart';

/// Builds the [EmulatorConfig] every Anyhoo app uses: Auth, Firestore and Storage on the emulators when
/// they are enabled, and the host and project id from `--dart-define`.
///
/// - `EMULATOR_HOST` sets the host, `localhost` if not defined.
/// - `EMULATOR_PROJECT_ID` sets [EmulatorConfig.emulatorProjectId], unset if empty.
///
/// Pass [hostIp] or [emulatorProjectId] to override the defines (mostly for tests).
EmulatorConfig standardEmulatorConfig({
  required Arguments arguments,
  required int authPort,
  required int firestorePort,
  required int storagePort,
  String? hostIp,
  String? emulatorProjectId,
}) {
  const hostDefine = String.fromEnvironment('EMULATOR_HOST', defaultValue: 'localhost');
  const projectDefine = String.fromEnvironment('EMULATOR_PROJECT_ID', defaultValue: '');
  final projectId = emulatorProjectId ?? projectDefine;
  return EmulatorConfig(
    emulatorProjectId: projectId.isNotEmpty ? projectId : null,
    hostIp: hostIp ?? hostDefine,
    authPort: authPort,
    firestorePort: firestorePort,
    storagePort: storagePort,
    overrideUseFirebaseEmulator: arguments.shouldUseFirebaseEmulator(),
    useFirebaseAuth: true,
    useFirebaseStorage: true,
    useFirebaseFirestore: true,
  );
}

/// Starts Firebase the way every Anyhoo app does and returns the [FirebaseInitializer], which owns the Auth,
/// Firestore and Storage instances (use its `getAuth`, `getFirestore` and `getStorage`, not `.instance`, as it may
/// use a second Firebase app for the emulator project id).
///
/// Call it from `AppEnvironment.initializeInfrastructure`. The per-project `FirebaseOptions` and the emulator
/// ports stay in the app:
///
/// ```dart
/// final firebase = await initializeFirebase(
///   arguments: arguments,
///   options: FirebaseOptionsResolver.forFlavor(flavor, useEmulator: arguments.shouldUseFirebaseEmulator()),
///   authPort: EmulatorPorts.auth,
///   firestorePort: EmulatorPorts.firestore,
///   storagePort: EmulatorPorts.storage,
/// );
/// ```
///
/// With `arguments.useFakeData` nothing is started.
Future<FirebaseInitializer> initializeFirebase({
  required Arguments arguments,
  required FirebaseOptions options,
  required int authPort,
  required int firestorePort,
  required int storagePort,
  String? hostIp,
  String? emulatorProjectId,
}) async {
  final initializer = FirebaseInitializer(
    arguments: arguments,
    emulatorConfig: standardEmulatorConfig(
      arguments: arguments,
      authPort: authPort,
      firestorePort: firestorePort,
      storagePort: storagePort,
      hostIp: hostIp,
      emulatorProjectId: emulatorProjectId,
    ),
  );
  await initializer.initialize(options);
  return initializer;
}
