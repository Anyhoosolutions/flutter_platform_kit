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
