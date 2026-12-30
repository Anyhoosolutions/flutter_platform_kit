# anyhoo_sharing

Receive what is shared to the app from the system share sheet (a link, some text, an image), pull the link out of it, and
save it through a cloud function. Moved from the `app/sharing` folder each app copied.

The package has the Dart side. The native side (iOS Share Extension, Android intent filters) has to be in each app,
see [Native setup](#native-setup).

## Using it

```dart
// 1. Listen for shares. The app decides what to show, so there is no router in here.
wrapApp: (context, router, app) => ShareIntentListener(
  onShared: (files) => router.router.push(SharedPostRoute(files: files)),
  child: app,
),

// 2. A share can hold several items. Each text or link item becomes a request.
final contents = sharedContentsFrom(files);
// contents.skipped has the images, videos, files and empty items that cannot be saved. Tell the user.

// 3. Save them. The client never throws: failures come back as a SharedSaveResult, one for each request.
final client = SharedContentClient(
  endpoint: cloudFunctionUri(functionName: 'parse-and-save-shared-content', ...), // from anyhoo_firebase
  idToken: () async => FirebaseServices.auth.currentUser?.getIdToken(),
);
final results = await client.saveAll(contents.requests);
```

- `ShareIntentListener`: calls `onShared` for a share that arrives while the app is running and for the share the app
  was opened with. The same share twice within two seconds is reported once. Does nothing on the web and desktop.
- `sharedContentsFrom(files)`: one request for each text or link item, plus the items it could not use (`skipped`).
  Nothing is dropped quietly: show the user what was skipped.
- `sharedContentFrom(file)`: one item. The first link becomes `url`, the other text becomes `rawText`. Images, videos
  and files give null, because their path is a local file and not text.
- `SharedContentClient`: `save` POSTs one request as JSON with `Authorization: Bearer <ID token>`. It maps the answers to
  messages (quota errors, gateway timeouts, no connection, signed out). Status code 0 means no answer came.
  `saveAll` saves several one after the other, so the function's quota is not hit all at once, and one failure does
  not stop the rest.
- `SharedMediaFile` and `SharedMediaType` are re-exported, so an app does not need `receive_sharing_intent` itself.

## As a feature

`SharingFeature` wraps the app in the `ShareIntentListener` and provides the `SharedContentClient` in one place, so the
app does not write them. See the Features section of `anyhoo_app_shell`'s README for the shell side.

```dart
final features = <AnyhooFeature>[
  SharingFeature<KaiselRouterConfig<AppRoute>>(
    onShared: (router, files) => showSharedPost(router, files), // the app shows its page for the share
    idToken: () async => FirebaseAuth.instance.currentUser?.getIdToken(),
    emulatorProjectId: 'demo-myapp',
    emulatorPort: 5001,
  ),
];
```

The page is the app's, because it uses the app's strings. It reads the client with `context.read<SharedContentClient>()`
and calls `save`. The type argument is the app's router config, so `onShared` gets it without a cast.

| Parameter | What it does |
|---|---|
| `onShared` | Called with the router and the shared items, whether the app was closed or running. The same share twice within two seconds is reported once. |
| `idToken` | The signed-in user's Firebase ID token, which the function checks. The package has no `firebase_auth` dependency. |
| `emulatorProjectId`, `emulatorPort` | The Functions emulator, used when `useEmulator` is on. |
| `useEmulator`, `deployedUrl` | Where the function is. They default to the `--dart-define`s `USE_FIREBASE_EMULATOR` and `PARSE_AND_SAVE_SHARED_CONTENT_URL`. A deployed build without the URL still starts: every save answers with a message naming the missing setting (status code 0). |
| `functionName` | `parse-and-save-shared-content` by default. |
| `clientOf`, `source` | Use another client, or another source of shares, for tests. |

## Native setup

`receive_sharing_intent` needs this in each app. See its README for the details.

**Android** (`AndroidManifest.xml`), on the main activity, which should also have `android:launchMode="singleTop"`:

```xml
<intent-filter>
    <action android:name="android.intent.action.SEND" />
    <category android:name="android.intent.category.DEFAULT" />
    <data android:mimeType="text/*" />
</intent-filter>
<!-- Add image/* for SEND and SEND_MULTIPLE if images can be shared too. -->
```

**iOS**
- A Share Extension target whose `ShareViewController` extends `RSIShareViewController`. Its `Info.plist` has the
  `NSExtensionActivationRule` for the types you accept (text, web URL, images).
- The same App Group on the Runner and the extension (entitlements), and an `AppGroupId` key in both `Info.plist` files.
- A `CFBundleURLTypes` entry with the scheme `ShareMedia-$(PRODUCT_BUNDLE_IDENTIFIER)` in the Runner `Info.plist`, which
  the extension uses to open the app.
