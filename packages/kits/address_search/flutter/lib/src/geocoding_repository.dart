import 'package:anyhoo_address_search_models/anyhoo_address_search_models.dart';

/// Forward geocoding: turns a free-text address into places with coordinates.
abstract class GeocodingRepository {
  /// Throws a `GeocodingException` when the search cannot run.
  Future<List<GeocodingResult>> search(String query);
}
