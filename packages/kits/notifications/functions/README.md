# anyhoo_notifications_functions

Cloud Functions logic for push notifications, in Dart. Pure Dart, no Flutter. The models are in
`anyhoo_notifications_models`, the app side in `anyhoo_notifications`. Plan: `docs/plans/anyhoo_notifications.md`.

## What is in it

| Type | Purpose |
|---|---|
| `NotificationSender` | `sendToUser(uid, message, category:)`, `sendToUsers`, `pruneStaleDevices` |
| `pruneStaleDevicesHandler` | The HTTP handler for the scheduled clean-up |
| `FcmClient` | The seam for sending. `AdminFcmClient` (in `firebase_admin.dart`) uses the Dart Admin SDK's `messaging().sendEach` |
| `DeviceRegistrationStore` | Listing and deleting registrations. `FirestoreDeviceRegistrationStore` (in `firestore.dart`), `InMemoryDeviceRegistrationStore` for tests |

## Using it

```dart
final firestore = firebase.adminApp.firestore();
final sender = NotificationSender(
  store: FirestoreDocumentStore(firestore),                  // anyhoo_functions_core/firestore.dart
  devices: FirestoreDeviceRegistrationStore(firestore),      // anyhoo_notifications_functions/firestore.dart
  fcm: AdminFcmClient(firebase.adminApp.messaging()),        // anyhoo_notifications_functions/firebase_admin.dart
);

// In the app's own trigger (for example when a training is published):
await sender.sendToUsers(
  memberUids,
  NotificationPayload(type: 'training_published', data: {'trainingId': id}, title: 'New training', body: '...'),
  category: trainingPublished, // the same NotificationCategory the app declares
);
```

A scheduled function calls the clean-up once a day or week. The app keeps the `onRequest` registration
(`firebase_functions` builds its deploy manifest from the app's own source):

```dart
firebase.https.onRequest(
  name: 'pruneStaleDevices',
  options: HttpsOptions(invoker: Invoker.public(), maxInstances: const Instances(1), secrets: [INTERNAL_SECRET_KEY]),
  internalOnly(
    () => INTERNAL_SECRET_KEY.value(),           // anyhoo_functions_core
    pruneStaleDevicesHandler(sender: () => sender), // `sender` built as above
  ),
);
```

## Behaviour

- **The category is required.** The sender reads `users/{uid}/settings/notifications` and sends nothing for a category
  the user turned off. A category with no stored choice uses its `defaultEnabled`.
- Devices switched off with the master toggle (`notificationsEnabled: false`) are skipped.
- Sends in batches of at most 500. A token FCM reports as unregistered or invalid deletes that registration; other
  failures are counted and kept.
- `pruneStaleDevices` deletes registrations not seen for 60 days (`lastSeenAt`, which apps refresh at most once a day).
- Triggers and copy stay in the apps. If a trigger has to be TypeScript in `functions-triggers`, it stays a thin wrapper
  that calls this code.

## Setup the app needs

`pruneStaleDevices` is a collection group query on `devices.lastSeenAt`. Add a collection group index (or a single-field
index exemption with scope "Collection group") for it to the app's `firestore.indexes.json`. Without it the query fails.

## Why `DeviceRegistrationStore` exists

`DocumentStore` has no collection listing or delete, and adding abstract methods to it would break other implementers of
the interface. The sender still reads preferences through `DocumentStore`.

## What is tested

The sender runs against `InMemoryDocumentStore` and a fake `FcmClient`: category and master-toggle filtering, batching,
dead-token removal, stale pruning. **`AdminFcmClient` and `FirestoreDeviceRegistrationStore` are only compiled, never
run:** no message was sent through FCM and no query ran against Firestore. Try both against the emulator and a real device
token before relying on them.
