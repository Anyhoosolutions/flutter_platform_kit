/// Base interface for authenticated users.
///
/// Apps should extend this interface to create their own user models
/// with app-specific fields and settings.
abstract interface class AnyhooUser {
  /// The unique id of the user. Usually the Firebase Auth uid.
  String get id;

  /// Convert user to JSON for storage/serialization.
  Map<String, dynamic> toJson();
}
