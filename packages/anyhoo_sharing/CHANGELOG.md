## 0.1.0

* New `SharingFeature`: sharing to the app as one entry in an app's feature list. It wraps the app in the `ShareIntentListener` (with the shell's new `wrapApp` hook), calls `onShared` with the app's router and the shared items, and provides the `SharedContentClient` for the cloud function, pointed at the emulator or the deployed URL. Needs `anyhoo_app_shell` 0.0.4.
* `SharedContentClient.endpoint` may be null, with `notConfiguredMessage`: a build without the function URL still starts, and every save answers with status code 0 and that message, instead of the app failing when it builds the client.
* Adds dependencies on `anyhoo_app_shell`, `anyhoo_firebase` and `flutter_bloc`.

## 0.0.1

* First version: `ShareIntentListener`, `sharedContentFrom` / `sharedContentsFrom` / `SharedContentRequest`, and `SharedContentClient` (`save`, `saveAll`) / `SharedSaveResult`, moved from the app copies. A share with several items now saves each text or link item and reports the rest as skipped, where the app copies only handled the first and sent the path of an image as text. The client uses `package:http`, so it also runs on the web instead of answering "device build only".
