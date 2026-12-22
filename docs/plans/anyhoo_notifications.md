# Plan: `anyhoo_notifications` (push notifications with FCM)

Three packages, following the split `anyhoo_collaboration` already uses (`_models`, `_flutter`, `_functions`), so the
Flutter app and the Dart functions agree on one set of types.

## Why

- No app has push today. clubstack's board has a Backlog task, "Push notifications for published trainings and RSVP
  reminders" ("likely the main reason people open the app"), and `docs/prd_prompt.md` asks about push as question 11
  for every new app. So the first consumer is clubstack.
- Push is the same plumbing every time and easy to get wrong: permission timing, token registration and refresh,
  stale tokens, sign-out, foreground display, tap handling, and the platform setup. The only app-specific parts are
  *what* triggers a notification, the copy, and where a tap goes.
- This is **new**, not a copy-move, so there is no "identical to the apps" baseline. Keep the first version small and
  prove it in clubstack before adding features.

## Design

### `packages/anyhoo_notifications_models` (pure Dart)

- `DeviceRegistration` (freezed): `installId`, `token`, `platform`, `appVersion`, `locale`, `createdAt`,
  `lastSeenAt`, `notificationsEnabled`.
- `NotificationPayload`: `type` (string the app defines), `data` (`Map<String, String>`; FCM data values are
  strings), plus optional `title`/`body` for foreground display. A pure `fromRemoteMessageData` constructor, so
  both sides parse one way. **No route names**: the app maps `type` and `data` to navigation.
- Firestore path constants: `users/{uid}/devices/{installId}`. One document per install, not per token, so a token
  refresh updates a document instead of leaving a stale one.
- `NotificationCategory` (the app's "event types"): `id`, `defaultEnabled`, optional `channelId`. The app declares its
  list once; the package has no built-in categories. The label shown to the user comes from the app's strings.
- `NotificationPreferences`: map of category id to bool, stored at `users/{uid}/settings/notifications` so the
  server can read it. A category missing from the map uses its `defaultEnabled`, so adding a category in a later
  app release needs no migration.

### `packages/anyhoo_notifications` (Flutter)

Depends on `firebase_messaging`, `flutter_local_notifications` (foreground display on Android; iOS shows banners via
`setForegroundNotificationPresentationOptions`), `anyhoo_notifications_models`, `anyhoo_auth`, `anyhoo_firebase`,
`flutter_bloc`.

- `NotificationService` (interface), `FirebaseNotificationService`, `FakeNotificationService` for fake-data mode and
  tests. Wrap `FirebaseMessaging` behind the interface; it is a singleton with no fake.
- Permission: `requestPermission()` is **not** called at start. The app decides when (after a value moment, or from a
  settings toggle) because iOS only prompts once. Exposes the status (`unknown`, `granted`, `denied`, `provisional`)
  and a way to open system settings. Android 13+ `POST_NOTIFICATIONS` goes through the same call.
- Registration: when signed in and permitted, write the `DeviceRegistration` to Firestore, listen to
  `onTokenRefresh`, update `lastSeenAt` at most once a day. **On sign-out, delete this install's document**, so the
  previous user stops getting the next user's pushes. Install id is generated once and kept in shared preferences.
- Incoming messages as streams: `onForegroundMessage`, `onTap` (including the notification that cold-started the
  app, via `getInitialMessage`). The app subscribes and maps to navigation; the package never imports a router.
- Background handler: Firebase requires a top-level or static function. Ship `anyhooBackgroundMessageHandler` that
  the app registers in `main`, and keep it free of app logic (data-only messages are the app's choice).
- `NotificationSettingsCubit` plus `NotificationSettingsSection` widget: master toggle, one toggle per
  `NotificationCategory` the app passes in (so the user decides which events they get pushes for),
  "open system settings" when denied. Strings come in as a `NotificationSettingsStrings` class, as in the settings
  plan. The section is meant to sit inside the settings page that `anyhoo_settings` provides.
- No hard-coded channels: `NotificationChannelSpec` list passed in by the app (Android channels cannot be changed
  after creation, so the app must own the ids).

### `packages/anyhoo_notifications_functions` (pure Dart, for `functions/`)

Depends on `anyhoo_functions_core` (`DocumentStore`) and `anyhoo_notifications_models`.

- `NotificationSender.sendToUser(uid, message, {required category})`: reads the user's devices through
  `DocumentStore`, skips the send when the user has turned that category off (or `notificationsEnabled` is false),
  sends in batches of at most 500, and **removes registrations whose token FCM reports as unregistered or
  invalid**. The FCM client is behind an interface (`FcmClient`), so tests use a fake and the Admin SDK is a
  separate import, as `firestore.dart` is in core.
- **Stale installs:** `pruneStaleDevices({maxAge})` deletes registrations whose `lastSeenAt` is older than `maxAge`
  (default 60 days). It is a plain function; an app calls it from one scheduled trigger. Cheap, so it is in the first
  version.
- `sendToUsers` only if clubstack needs it (it needs "everyone in a club", which is probably a list of uids from its
  own data).
- **As much as possible is Dart.** If a Cloud Function trigger has to be TypeScript in `functions-triggers`, it stays
  a thin wrapper that calls the Dart code, the way the other triggers do.
- **Prove first:** whether the Dart Admin SDK used by our functions supports FCM sending (`messaging().sendEach`).
  If not, the fallback is the HTTP v1 API with a service-account token. If neither works, the send call goes
  through a thin TypeScript trigger that calls the Dart logic for everything else (which devices, which categories,
  pruning). Decide before building.
- Triggers (publish a training, reminder schedule) stay in the apps: they are the app-specific part.

### Rules and wiring

- `anyhoo_firestore_rules` gets a fragment: a user can read, write and delete only `users/{uid}/devices/*` and
  `users/{uid}/settings/notifications`, with field validation. Separate small PR, after the models package defines the
  fields (see the rules plan).
- App-side setup the packages cannot do, written in the README: iOS Push Notifications and Background Modes
  capabilities, an APNs auth key uploaded to Firebase, `firebase-messaging-sw.js` for web, the Android 13 permission
  and the default channel meta-data, `Info.plist` `FirebaseAppDelegateProxyEnabled` decision.

## Steps

Draft PRs, **stacked** (each based on the one below, created with `gh stack`, squash-merged bottom-up). A package gets
more than one PR when it is big enough to review in two parts; PR 2 and 3 split the Flutter package for that reason.

1. **PR 1, `anyhoo_notifications_models`.** Models, `NotificationCategory`, path constants, payload parsing, tests.
2. **PR 2, `anyhoo_notifications` core.** Service interface and fake, permission, registration and sign-out
   deletion, message streams, background handler. Tests with a fake service and the repo's Firestore fake (check what
   `anyhoo_collaboration_flutter` uses).
3. **PR 3, `anyhoo_notifications` settings.** `NotificationSettingsCubit`, `NotificationSettingsSection`,
   `NotificationSettingsStrings`, preferences read and write. Widgetbook story (clubstack's `widgetbook/` shows the
   pattern).
4. **PR 4, `anyhoo_notifications_functions`.** Needs `anyhoo_functions_core` PR 1 merged for `DocumentStore`. First
   answer the Admin SDK question above. Sender with category check, invalid-token pruning, `pruneStaleDevices`,
   tests against `InMemoryDocumentStore`.
5. **PR 5, rules fragment** in `anyhoo_firestore_rules`: devices and `settings/notifications`.
6. Adoption in clubstack (its own PR in its own repo, after the kit PRs merge): one real trigger, "training
   published". The README gets the lessons from that.

## Out of scope

- Which events notify, and their copy. Apps own both.
- Future improvements, not in the first version: rich notifications (images, actions), topics, email and SMS.
- Scheduled local notifications, badge counts, notification inbox/history.
- Provisioning APNs keys or any Firebase console setting; touching an app.

## Risks

- **Not testable end to end here.** iOS delivery needs a real device (or an Apple-silicon simulator with an APNs
  payload file), Android needs Play services. The PRs must say plainly that delivery was never run on a device and
  list what was only unit-tested.
- Permission prompt burned: iOS never asks twice. The README must show the "ask after a value moment" pattern, and
  the package must not request on start.
- Stale and cross-user tokens (sign-out deletion, unregistered pruning) are the two defects every home-grown
  implementation has. Test both explicitly.
- `firebase_messaging` and `flutter_local_notifications` add native build weight and Gradle/Pod constraints; check
  that they resolve in the workspace on Flutter 3.47.x before writing code.
- Privacy: tokens are personal data. State the retention rule (delete on sign-out and on account deletion, so the
  account-deletion flow in `anyhoo_settings`/functions must also remove `users/{uid}/devices`) in the README.
- Interaction with App Check: once enforced, FCM registration writes to Firestore need a valid token, which is a
  reason to adopt [anyhoo_app_check](anyhoo_app_check.md) in monitor mode first.
