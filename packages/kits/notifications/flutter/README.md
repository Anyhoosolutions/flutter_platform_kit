# anyhoo_notifications

Push notifications with FCM for Flutter apps: permission, device registration, message streams, a background handler
and a settings section. Routing stays in the app.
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
| `NotificationSettingsSection` + `NotificationSettingsCubit` | Master toggle, one toggle per `NotificationCategory` the app passes in, and a button to the system settings when permission was refused |
| `NotificationPreferencesRepository` | Stores the per-category choices at `users/{uid}/settings/notifications` (Firestore and in-memory) |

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

### The settings section

```dart
BlocProvider(
  create: (_) => NotificationSettingsCubit(
    service: service,
    registrar: registrar, // already started for this user
    preferences: FirestoreNotificationPreferencesRepository(firestoreService: firestore),
    categories: appCategories, // your NotificationCategory list
  )..load(uid),
  child: NotificationSettingsSection(
    strings: const NotificationSettingsStrings(/* all required */),
    categoryLabel: (category) => labelFor(category.id), // localised by the app
  ),
)
```

The master switch asks for permission the first time it is turned on. After a refusal the section shows the message and
a button to the system settings; call `cubit.refreshPermission()` when the app resumes, so a grant made there is picked up.

## As a feature

`NotificationsFeature` does the set-up above in one place, so the app does not write it: it sets up the service once with
the channels, keeps this install registered for whoever is signed in (including a person who signs in later, and
unregistering on sign-out), forwards taps, and provides `PushNotifications` (the service, the preferences, the registrar)
to the app. It never asks for permission. Where push is not set up (`fake`, web, desktop) nothing real starts. See the
Features section of `anyhoo_app_shell`'s README for the shell side.

```dart
// main(), after Firebase has started and before runApp
registerNotificationBackgroundHandler();

final features = <AnyhooFeature>[
  NotificationsFeature<User>(
    channels: appNotificationChannels,
    categories: appNotificationCategories,
    openSettings: openAppSettings, // permission_handler
    appVersion: const AppVersion().version, // the version the About page shows
    onTap: (payload) => navigator.onTap(payload), // the app's router opens the page in payload.data['path']
    fake: useFake,
  ),
];
```

The app's repository providers must supply a `FirestoreService`, unless `fake` or the repositories are given.
`registerNotificationBackgroundHandler` has to be called in `main` and cannot be part of the feature: Firebase wants it
before the shell builds its providers.

The settings card is a widget in the kit. Put it in the app's settings page:

```dart
NotificationSettings<User>(
  strings: NotificationSettingsStrings(title: t.title, masterLabel: t.masterLabel, ...),
  categoryLabel: (category) => labelFor(category.id),
)
```

It makes and loads the cubit for the signed-in user, picks up a permission granted in the system settings when the app
comes back, and is hidden where push is not set up.

| Parameter | What it does |
|---|---|
| `channels`, `categories` | The Android channels and the events the app can notify about. |
| `openSettings` | `permission_handler`'s `openAppSettings`, for the button to the system settings. Needed unless `fake`. |
| `appVersion` | The version written to the device registration, such as `const AppVersion().version`: the same one the About page and the min-version gate show. |
| `onTap` | A tapped notification, including the one that cold-started the app. The app maps it to a route. |
| `fake` | Keeps everything in memory and starts nothing, for the fake environment, widgetbook and tests. |
| `supported` | Whether this platform has push set up. Android and iOS by default. |
| `service`, `deviceRegistrations`, `preferences` | Use these instead of the Firebase and Firestore ones, for tests. |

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

The registrar, install id, permission status, fake service, Firestore repository paths, the settings cubit and the
settings section have unit and widget tests. A widgetbook story (`widgetbook/lib/anyhoo_notifications`) shows the
section for each permission status.
`FirebaseNotificationService` has none: `firebase_messaging` and `flutter_local_notifications` are singletons with no
fake, and **delivery has not been run on a device**.
