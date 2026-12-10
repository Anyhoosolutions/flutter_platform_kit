import 'package:anyhoo_auth/services/anyhoo_auth_exception.dart';

/// Abstract interface for authentication services.
///
/// Implement this interface to create custom authentication services.
/// This makes it easy to extend and create new authentication implementations.
///
/// Example:
/// ```dart
/// class MyCustomAuthService implements AnyhooAuthService {
///   @override
///   Future<Map<String, dynamic>> loginWithEmailAndPassword(String email, String password) async {
///     // Your custom login implementation
///   }
///
///   // Implement other required methods...
/// }
/// ```
abstract class AnyhooAuthService {
  /// Current authenticated user, null if not logged in.
  Map<String, dynamic>? get currentUser;

  /// Whether a user is currently logged in.
  bool get isAuthenticated => currentUser != null;

  Stream<Map<String, dynamic>?> get authStateChanges;

  /// Log in with email and password.
  ///
  /// Throws an exception if login fails.
  Future<void> loginWithEmailAndPassword(String email, String password);

  /// Creates a new account with [email] and [password] and signs it in.
  ///
  /// Use [linkWithEmailAndPassword] instead to upgrade a guest and keep its uid.
  /// Throws [AnyhooAuthException] with `email-already-in-use`, `weak-password`
  /// or `invalid-email`.
  Future<void> createUserWithEmailAndPassword(String email, String password);

  /// Sends a password reset email to [email].
  ///
  /// Succeeds whether or not an account exists for [email], so callers cannot
  /// use it to discover accounts. Throws [AnyhooAuthException] with
  /// `invalid-email` for a malformed address.
  Future<void> sendPasswordResetEmail(String email);

  /// Log in with Google.
  ///
  /// Throws an exception if login fails or if Google login is not supported.
  Future<void> loginWithGoogle();

  /// Log in with Apple.
  ///
  /// Throws an exception if login fails or if Apple login is not supported.
  Future<void> loginWithApple();

  /// Log in with anonymous provider.
  ///
  /// Returns a Map with user data that can be converted by a [UserConverter].
  /// Throws an exception if login fails or if anonymous login is not supported.
  Future<void> loginWithAnonymous();

  /// Upgrades the signed-in anonymous user by linking a Google account.
  ///
  /// The uid is kept, so everything the guest owns stays theirs.
  /// Throws [AnyhooAuthException] with `credential-already-in-use` when the
  /// Google account already belongs to another user, or `no-user` when nobody
  /// is signed in.
  Future<void> linkWithGoogle();

  /// Upgrades the signed-in anonymous user by linking an Apple account.
  ///
  /// Throws the same [AnyhooAuthException] codes as [linkWithGoogle].
  Future<void> linkWithApple();

  /// Upgrades the signed-in anonymous user by linking an email and password.
  ///
  /// Throws [AnyhooAuthException] with `email-already-in-use` or
  /// `credential-already-in-use` when the email already has an account,
  /// `weak-password`, or `no-user`.
  Future<void> linkWithEmailAndPassword(String email, String password);

  /// Log out the current user.
  ///
  /// Clears the current user and optionally calls the logout API.
  Future<void> logout();

  /// Set the current user (useful for restoring from storage).
  void setUser(Map<String, dynamic> user);

  /// Clear the current user without calling logout API.
  void clearUser();

  /// Updates the Firebase Auth display name for the signed-in user.
  Future<void> updateDisplayName(String displayName);

  /// Sends a verification email to the signed-in user.
  Future<void> sendEmailVerification();

  /// Reauthenticates with [currentPassword] and sets [newPassword].
  ///
  /// Throws [AnyhooAuthException] with `wrong-password` or `weak-password`.
  Future<void> updatePassword({
    required String currentPassword,
    required String newPassword,
  });

  /// Deletes the signed-in Firebase Auth user.
  ///
  /// Pass [currentPassword] for an email/password account so the session can
  /// be reauthenticated first. Throws [AnyhooAuthException] with
  /// `requires-recent-login` when Firebase still requires a fresh sign-in.
  Future<void> deleteAccount({String? currentPassword});
}
