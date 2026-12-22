import 'package:anyhoo_models/anyhoo_models.dart';

/// Forward geocoding: turns a free-text address into places with coordinates.
abstract class GeocodingRepository {
  /// Throws a `GeocodingException` when the search cannot run.
  Future<List<GeocodingResult>> search(String query);
}
