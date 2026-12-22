import 'package:anyhoo_address_search_models/anyhoo_address_search_models.dart';

/// Places returned by [searchFakeAddresses] in the Functions emulator, so local
/// runs need no Geoapify key and spend no real quota.
const fakeAddresses = <GeocodingResult>[
  GeocodingResult(
    displayName: 'Stockholm, Sweden',
    latitude: 59.3293,
    longitude: 18.0686,
  ),
  GeocodingResult(
    displayName: 'Gothenburg, Sweden',
    latitude: 57.7089,
    longitude: 11.9746,
  ),
  GeocodingResult(
    displayName: 'Malmö, Sweden',
    latitude: 55.605,
    longitude: 13.0038,
  ),
  GeocodingResult(
    displayName: 'Uppsala, Sweden',
    latitude: 59.8586,
    longitude: 17.6389,
  ),
  GeocodingResult(
    displayName: 'Paris, France',
    latitude: 48.8566,
    longitude: 2.3522,
  ),
  GeocodingResult(
    displayName: 'London, United Kingdom',
    latitude: 51.5074,
    longitude: -0.1278,
  ),
];

Future<List<GeocodingResult>> searchFakeAddresses(String query) async {
  final needle = query.trim().toLowerCase();
  if (needle.isEmpty) {
    return const [];
  }
  return [
    for (final place in fakeAddresses)
      if (place.displayName.toLowerCase().contains(needle)) place,
  ];
}
