import 'package:anyhoo_address_search_models/anyhoo_address_search_models.dart';
import 'package:test/test.dart';

void main() {
  const paris = GeocodingResult(displayName: 'Paris', latitude: 48.85, longitude: 2.35);

  test('round-trips through JSON', () {
    expect(GeocodingResult.fromJson(paris.toJson()), paris);
  });

  test('AddressSearchResponse.fromData skips malformed entries and bad shapes', () {
    final response = AddressSearchResponse.fromData({
      'results': [
        paris.toJson(),
        {'displayName': 'no coords'},
        'junk',
      ],
    });
    expect(response.results, [paris]);
    expect(AddressSearchResponse.fromData(null).results, isEmpty);
    expect(AddressSearchResponse.fromData({'results': 3}).results, isEmpty);
  });

  test('AddressSearchResponse.toJson matches the wire format', () {
    expect(const AddressSearchResponse(results: [paris]).toJson(), {
      'results': [paris.toJson()],
    });
  });
}
