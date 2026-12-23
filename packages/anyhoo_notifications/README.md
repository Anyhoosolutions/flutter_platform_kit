# anyhoo_notifications

Push notifications with FCM for Flutter apps: permission, device registration, message streams and a background
handler. The settings UI (`NotificationSettingsSection`) is added in the next PR of the stack; routing stays in the app.
Plan: `docs/plans/anyhoo_notifications.md`. Models are in `anyhoo_notifications_models`.

## What is in it

| Type | Purpose |
|---|---|
| `NotificationService` | The interface the app uses. `FirebaseNotificationService` for real, `FakeNotificationService` for fake-data mode and tests |
| `NotificationRegistrar` | Keeps `users/{uid}/devices/{installId}` in sync: write on permission, update on token refresh, `lastSeenAt` at most daily, delete on sign-out |
| `DeviceRegistrationRepository` | Firestore and in-memory implementations |
| `InstallIdStore` | One random id per install, kept in shared preferences |
| `NotificationChannelSpec` | An Android channel the app declares (the package has none built in) |
| `anyhooBackgroundMessageHandler` | Top-level function Firebase requires, with no app logic |

## Using it

```dart
// main(), after Firebase.initializeApp
FirebaseMessaging.onBackgroundMessage(anyhooBackgroundMessageHandler);

final service = FirebaseNotificationService(openSettings: openAppSettings);
await service.initialize(channels: [
  NotificationChannelSpec(id: 'trainings', name: 'Trainings'),
]);

final registrar = NotificationRegistrar(
  service: service,
  repository: FirestoreDeviceRegistrationRepository(firestoreService: firestore),
  installIds: InstallIdStore(),
  appVersion: packageInfo.version,
  platform: DevicePlatform.android,
  locale: () => PlatformDispatcher.instance.locale.toLanguageTag(),
);
registrar.bindToAuth(authCubit.stream.map((s) => s.user?.id));

// Navigation is the app's job:
service.onTap.listen((payload) => router.go(routeFor(payload)));
```

## Rules to follow

- **Do not ask for permission on start.** iOS only prompts once. Call `requestPermission()` after the user has seen why
  pushes are useful (or from a settings toggle), then `registrar.syncRegistration()`.
- **Call `registrar.unregister()` before signing out.** After sign-out the Firestore rules no longer allow the delete.
  `bindToAuth` tries anyway, and the token is always deleted, so a leftover document points at a dead token and the
  sender prunes it. This is what stops the previous user's pushes reaching the next user.
- Tokens are personal data: delete on sign-out and on account deletion (the account deletion flow must also remove
  `users/{uid}/devices`).
- `onTap` delivers the notification that cold-started the app to its first listener.

## App setup the package cannot do

iOS: Push Notifications and Background Modes capabilities, an APNs auth key uploaded to Firebase, and a decision on
`FirebaseAppDelegateProxyEnabled`. Android 13+: `POST_NOTIFICATIONS` in the manifest and a default channel meta-data.
Web: `firebase-messaging-sw.js`.

## What is tested

The registrar, install id, permission status, fake service and Firestore repository paths have unit tests.
`FirebaseNotificationService` has none: `firebase_messaging` and `flutter_local_notifications` are singletons with no
fake, and **delivery has not been run on a device**.
