# anyhoo_address_search

Address search for Flutter apps. A bottom sheet lets the user type an address and returns the place they
tap. It talks to the `searchAddresses` function from `anyhoo_address_search_functions`.

Searches only run when the user taps Search, because every search counts against the daily `geocoding`
quota. The sheet shows a specific message when the user or global limit is reached.

```dart
// Provide a repository above the sheet.
RepositoryProvider<GeocodingRepository>(
  create: (_) => useFake
      ? FakeGeocodingRepository()
      : HttpGeocodingRepository(
          endpoint: searchAddressesUri(
            useEmulator: const bool.fromEnvironment('USE_FIREBASE_EMULATOR'),
            deployedUrl: const String.fromEnvironment('SEARCH_ADDRESSES_URL'),
            emulatorProjectId: 'demo-myapp',
            emulatorPort: 5001,
          ),
          idToken: () async => FirebaseAuth.instance.currentUser?.getIdToken(),
        ),
  child: ...,
);

final place = await AddressSearchSheet.show(context, strings: AddressSearchStrings(title: t.addressSearch.title, ...));
```

The package has no Firebase dependency: the app passes the ID token function. Pass translated
`AddressSearchStrings`; the defaults are English. `AddressSearchKeys` has the widget keys for tests.
