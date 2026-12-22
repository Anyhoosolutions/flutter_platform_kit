import 'dart:convert';

enum GeocodingFailure {
  /// The user is signed out or the ID token was rejected.
  unauthenticated,

  /// The user used up their own `geocoding` quota for the day.
  userQuota,

  /// Everyone together used up the `geocoding` quota for the day, or it is disabled.
  globalQuota,

  /// The `searchAddresses` URL is missing for this flavor.
  notConfigured,

  /// Network error, provider error, or anything else.
  failed,
}

class GeocodingException implements Exception {
  const GeocodingException(this.failure, [this.message]);

  /// Maps a `searchAddresses` error response (see `anyhoo_address_search_functions`).
  factory GeocodingException.fromResponse(int statusCode, String body) {
    final message = _errorFrom(body);
    return switch (statusCode) {
      401 => GeocodingException(GeocodingFailure.unauthenticated, message),
      429 when _reasonFrom(body) == 'disabled' => GeocodingException(
        GeocodingFailure.globalQuota,
        message,
      ),
      429 => GeocodingException(GeocodingFailure.userQuota, message),
      503 => GeocodingException(GeocodingFailure.globalQuota, message),
      _ => GeocodingException(
        GeocodingFailure.failed,
        message ?? 'HTTP $statusCode',
      ),
    };
  }

  final GeocodingFailure failure;
  final String? message;

  static String? _errorFrom(String body) => _field(body, 'error');

  static String? _reasonFrom(String body) => _field(body, 'reason');

  static String? _field(String body, String key) {
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map && decoded[key] is String) {
        return decoded[key] as String;
      }
    } catch (_) {
      // Not JSON.
    }
    return null;
  }

  @override
  String toString() => message ?? failure.name;
}
