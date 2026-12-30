## 0.2.0

New `AddressSearchFeature`: the address search kit as one entry in an app's feature list. It provides the
`GeocodingRepository` (the fake with `fake`, otherwise the HTTP one for the `searchAddresses` function, with the
emulator or the deployed URL), so an app no longer declares it in its repository interface, production and fake
repositories, app spec and widgetbook host. Adds a dependency on `anyhoo_app_shell`.

## 0.1.0

- First version: `AddressSearchSheet`, `GeocodingCubit`, `HttpGeocodingRepository`, `FakeGeocodingRepository`,
  `GeocodingException`, `searchAddressesUri`, coordinate formatting.
