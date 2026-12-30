## 0.3.0

`NotificationsFeature` starts with the shell's new `wrapBelowProviders` hook, not with a `lazy: false` cubit. `NotificationsStarter`, which only existed for that, is removed. Needs `anyhoo_app_shell` 0.0.4.

## 0.2.0

New `NotificationsFeature`: the notifications kit as one entry in an app's feature list. It sets up the
`NotificationService` once, keeps the install registered for the signed-in user (and unregistered on sign-out), forwards
taps to `onTap`, and provides `PushNotifications`. New `NotificationSettings` widget: the settings card with its cubit
made and loaded for the signed-in user. New `registerNotificationBackgroundHandler()`, which does nothing where push is
not set up. Adds dependencies on `anyhoo_app_shell`, `anyhoo_auth` and `anyhoo_models`.

## 0.1.0

First version: `NotificationService` (Firebase and fake), `NotificationRegistrar`, device registration, install id,
channels, the background handler and the settings section.
