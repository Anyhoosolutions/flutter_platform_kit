
# anyhoo_firebase

This package helps setting up Firebase, using an optional `Arguments` object to tell if it should use a Firebase emulator or not.
It will also initiate the `Firestore`, `Firebase auth`, and `Firebase storage` themselves.

## Usage

### Starting Firebase

`initializeFirebase` is what every app's `initializeInfrastructure` does: build the emulator config, create the
`FirebaseInitializer` and initialize it. Pass the app's own `FirebaseOptions` and emulator ports.

```dart
final firebase = await initializeFirebase(
  arguments: arguments,
  options: FirebaseOptionsResolver.forFlavor(flavor, useEmulator: arguments.shouldUseFirebaseEmulator()),
  authPort: EmulatorPorts.auth,
  firestorePort: EmulatorPorts.firestore,
  storagePort: EmulatorPorts.storage,
);
```

The host comes from `--dart-define=EMULATOR_HOST=...` (default `localhost`) and the emulator project id from
`--dart-define=EMULATOR_PROJECT_ID=...`. With `arguments.useFakeData` nothing starts. Telemetry
(`Telemetry.attachFirebase`) is a separate call in the app, so this package does not depend on it.

### Options and instances

- `EmulatorFirebaseOptions('demo-myapp').currentPlatform` gives placeholder options for the emulator. Use one `demo-`
  project id per app.
- `resolveFirebaseOptions(flavorName:, useEmulator:, emulator:, staging:, prod:)` picks the options for the active
  flavor. Each option is a function, so only the one used is read (a generated `currentPlatform` throws on a platform
  the app was not configured for). The generated `firebase_options*.dart` files stay in the app, unedited. On the web
  it also sets `authDomain` of the staging and prod options with `webAuthDomain` (below).
- `webAuthDomain(projectId: ...)` is what the resolver uses for the web `authDomain`: the page's host if it is
  `<project>.web.app` or `<project>.firebaseapp.com` (or in `extraHosts`), otherwise the options' own `authDomain`.
  Google sign-in then works on both domains. A custom domain must be under Authentication > Settings > Authorized
  domains; pass it as `extraHosts` only if Firebase Hosting serves it (sign-in by redirect).
- `FirebaseServices.use(initializer)`, then `FirebaseServices.auth`, `.firestore` and `.storage` instead of
  `.instance`, so a second Firebase app for the emulator project id is respected. Without `use` (unit tests) they fall
  back to `.instance`.

### Emulator project id

`EmulatorConfig.emulatorProjectId` is optional. When the emulator is enabled and this is set, `FirebaseInitializer.initialize` keeps the `FirebaseOptions` you passed in and replaces only `projectId`. Auth, Firestore, and Storage still use the default app. When it is null or blank, the project id from `FirebaseOptions` is unchanged.

Use the project id the emulator was started with (`.firebaserc`, or `firebase emulators:start --project …`). `firebase.json` does not contain it. A `demo-` prefix marks a demo project that does not need a real Firebase project.

```dart
final emulatorConfig = EmulatorConfig(
  hostIp: 'localhost',
  firestorePort: 8080,
  emulatorProjectId: 'demo-listwhatever',
);
```

### AnyhooStorageService

This is basically a wrapper for FirebaseStorage (for now), but also exposes a fake implementation that can be used for testing (`AnyhooFakeStorageService`).
It also provides the ability to later support other storage platforms as needed.

