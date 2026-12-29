import 'package:anyhoo_models/anyhoo_models.dart';

/// The profile-related fields the page shows, read from the app's user.
class ProfileIdentity {
  const ProfileIdentity({
    this.name = '',
    this.photoUrl = '',
    this.email = '',
    this.emailVerified = false,
    this.isAnonymous = false,
    this.providerIds = const [],
  });

  final String name;
  final String photoUrl;
  final String email;
  final bool emailVerified;
  final bool isAnonymous;
  final List<String> providerIds;
}

/// Maps the app's user type to what the profile page needs. `AnyhooUser` only has an id, so each app says where
/// the name, email and sign-in providers live on its own user.
class ProfileUserAdapter<T extends AnyhooUser> {
  const ProfileUserAdapter({required this.identityOf, required this.withName});

  /// Reads the profile fields from the app's user.
  final ProfileIdentity Function(T user) identityOf;

  /// Returns a copy of the user with a new display name.
  final T Function(T user, String name) withName;
}
