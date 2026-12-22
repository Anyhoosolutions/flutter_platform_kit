/// One place returned by an address search.
class GeocodingResult {
  const GeocodingResult({
    required this.displayName,
    required this.latitude,
    required this.longitude,
  });

  /// Reads one result. Throws if a field is missing or mistyped.
  factory GeocodingResult.fromJson(Map<String, dynamic> json) => GeocodingResult(
        displayName: json['displayName'] as String,
        latitude: (json['latitude'] as num).toDouble(),
        longitude: (json['longitude'] as num).toDouble(),
      );

  final String displayName;
  final double latitude;
  final double longitude;

  Map<String, dynamic> toJson() => {
        'displayName': displayName,
        'latitude': latitude,
        'longitude': longitude,
      };

  @override
  bool operator ==(Object other) =>
      other is GeocodingResult &&
      other.displayName == displayName &&
      other.latitude == latitude &&
      other.longitude == longitude;

  @override
  int get hashCode => Object.hash(displayName, latitude, longitude);

  @override
  String toString() => 'GeocodingResult($displayName, $latitude, $longitude)';
}

/// The body of a `searchAddresses` response: `{"results": [...]}`.
class AddressSearchResponse {
  const AddressSearchResponse({this.results = const []});

  /// Reads a response body. Anything that is not a list of result maps gives no results, and malformed
  /// entries are skipped, so a newer or odd backend never crashes the client.
  factory AddressSearchResponse.fromData(Object? data) {
    final raw = data is Map ? data['results'] : null;
    if (raw is! List) {
      return const AddressSearchResponse();
    }
    final results = <GeocodingResult>[];
    for (final item in raw) {
      if (item is! Map) {
        continue;
      }
      try {
        results.add(GeocodingResult.fromJson({for (final e in item.entries) e.key.toString(): e.value}));
      } on TypeError {
        continue;
      }
    }
    return AddressSearchResponse(results: results);
  }

  final List<GeocodingResult> results;

  Map<String, dynamic> toJson() => {'results': [for (final r in results) r.toJson()]};
}
