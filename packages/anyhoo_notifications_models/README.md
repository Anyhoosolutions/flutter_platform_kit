# anyhoo_notifications_models

Pure Dart models for push notifications: device registrations, app-defined categories, per-user preferences and the
payload an app receives. Used by both Flutter apps and Cloud Functions, so it **must never import Flutter**.

Part of a stack: this package, then `anyhoo_notifications` (Flutter) and `anyhoo_notifications_functions` (sending).
The plan is in `docs/plans/anyhoo_notifications.md`.

## What is in it

| Type | Purpose |
|---|---|
| `DeviceRegistration` | Stored at `users/{uid}/devices/{installId}`: `token`, `platform`, `appVersion`, `locale`, `createdAt`, `lastSeenAt`, `notificationsEnabled` |
| `NotificationCategory` | An event type the app declares: `id`, `defaultEnabled`, optional Android `channelId` |
| `NotificationPreferences` | Stored at `users/{uid}/settings/notifications`: category id to bool |
| `NotificationPayload` | What a push carries: `type`, string `data`, optional `title` and `body`. `fromRemoteMessageData` parses it |
| path helpers | `devicesCollectionPath`, `devicePath`, `notificationPreferencesPath` |

## Notes

- One document per **install**, not per token, so a token refresh updates the document instead of leaving a stale one.
- A category with no stored choice uses `defaultEnabled`, so adding a category in a later app release needs no migration.
- `NotificationPayload` has no route names. The app maps `type` and `data` to navigation.
- Tokens are personal data. Delete the device document on sign-out and on account deletion.
- Generated files are committed. After changing a model run `dart run build_runner build` in this folder.

## Rules fragment

`rules/fragments/notifications.rules` is the Firestore rules fragment for this kit. It needs `auth` from
`anyhoo_firestore_rules`. Include it in the app's `rules/app.rules` with `// @include notifications` and run
`dart run anyhoo_firestore_rules:build`. Its emulator tests are in `rules-tests/`; run them with `npm test` in
`packages/anyhoo_firestore_rules`.
