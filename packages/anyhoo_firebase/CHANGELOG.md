## 0.0.24

* Add `cloudFunctionUri`: the URL of an HTTP Cloud Function on the functions emulator or from the deployed Gen2 URL, with a clear error when the deployed URL is not configured

## 0.0.23

* Add `EmulatorFirebaseOptions(projectId)` (placeholder options for the emulator, one `demo-` project id per app) and `resolveFirebaseOptions` (emulator, staging or prod options for the active flavor)
* Add `webAuthDomain`, and `resolveFirebaseOptions` uses it on the web to set `authDomain` of the staging and prod options, so Google sign-in works on both `*.web.app` and `*.firebaseapp.com` without editing the generated `firebase_options.dart`
* Add `FirebaseServices`: the Auth, Firestore and Storage instances of the `FirebaseInitializer`, falling back to `.instance` in tests

## 0.0.22

* Add `initializeFirebase` and `standardEmulatorConfig`: the Firebase start-up every app copied (emulator config from `EMULATOR_HOST` / `EMULATOR_PROJECT_ID`, then `FirebaseInitializer.initialize`). Call it from `AppEnvironment.initializeInfrastructure`; options and emulator ports stay in the app

## 0.0.21

* `AnyhooUploadTask.getDownloadUrl()` now waits for the upload to finish. It used to ask for the URL straight away, which failed with `object-not-found` whenever the upload had not finished yet

## 0.0.20

* Add optional `EmulatorConfig.emulatorProjectId` so emulator runs can use a different Firebase project id than production `FirebaseOptions`

## 0.0.19

* Add `FirestoreWhere` filters for `getCollection` / `watchCollection`
* Stop exposing `FirestoreService.firestore` so callers stay on the converted API

## 0.0.18

* Convert ISO-8601 strings to Firestore `Timestamp` on write and `Timestamp` to UTC ISO-8601 strings on read so Freezed models can keep `DateTime` without converters

## 0.0.17

* Convert Firestore `Timestamp` to UTC `DateTime` and back
* Wrap document conversions in `FirestoreConversionException` with document and field path

## 0.0.16

* Resolve Firebase emulator host for macOS, Windows, Linux, and Fuchsia (`localhost`)
* Log chosen emulator host with platform and `useDeviceEmulator`; warn when Auth/Firestore/Storage emulator is enabled but host is null

## 0.0.15

* Allow _shouldSetupErrorHandling

## 0.0.14

* Allow uploading to Storage with mime type

## 0.0.13

* Add Sentry logging

## 0.0.12

* Small fix for Google log in
* Logging

## 0.0.11
 
* Update UploadTask API

## 0.0.10
 
* Add isComplete method and change name getPath => getDownloadUrl

## 0.0.9
 
* AnyhooStorageService

## 0.0.8
 
* EmulatorConfig

## 0.0.7
 
* Expose methods for JSON for FirestoreService

## 0.0.6
 
* Export firestore_service.dart

## 0.0.5
 
* Change class names

## 0.0.4

* Revert to have references using path

## 0.0.3

* Reference anyhoo_core using Git

## 0.0.2 

* Analytics
* Crashlytics

## 0.0.1

* FirebaseInitializer
