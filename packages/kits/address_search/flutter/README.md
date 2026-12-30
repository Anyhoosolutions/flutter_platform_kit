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

## As a feature

`AddressSearchFeature` provides the `GeocodingRepository` in one place, so the app does not declare it in its repository
interface, its production and fake repositories, its app spec and its widgetbook host. See the Features section of
`anyhoo_app_shell`'s README for the shell side.

```dart
final features = <AnyhooFeature>[
  AddressSearchFeature(
    idToken: () async => FirebaseAuth.instance.currentUser?.getIdToken(),
    emulatorProjectId: 'demo-myapp',
    emulatorPort: 5001,
    fake: useFake,
  ),
];
```

There is no page or cubit to register: open the sheet where the app wants a place picked, with
`AddressSearchSheet.show(context, strings: ...)`.

| Parameter | What it does |
|---|---|
| `idToken` | The signed-in user's Firebase ID token, which the function checks. Needed unless `fake` or `repositoryOf`. |
| `emulatorProjectId`, `emulatorPort` | The Functions emulator, used when `useEmulator` is on. |
| `fake` | Keeps the search in memory (`FakeGeocodingRepository`), for the fake environment, widgetbook and tests. |
| `useEmulator`, `deployedUrl` | Where the function is. They default to the `--dart-define`s `USE_FIREBASE_EMULATOR` and `SEARCH_ADDRESSES_URL`. An empty URL fails searches with `notConfigured`. |
| `repositoryOf` | Use this repository instead of the fake or HTTP one. It gets a `BuildContext` below the app's own repository providers. |

