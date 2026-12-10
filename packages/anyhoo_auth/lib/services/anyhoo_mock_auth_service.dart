import 'dart:async';

import 'package:anyhoo_auth/services/anyhoo_auth_exception.dart';
import 'package:anyhoo_auth/services/anyhoo_auth_service.dart';

/// Mock implementation of [AnyhooAuthService] for testing and development.
///
/// Provides a ready-to-use authentication service that simulates API calls
/// without requiring actual backend services. Useful for development, testing,
/// and demos.
///
/// Example:
/// ```dart
/// final mockAuthService = AnyhooMockAuthService();
/// ```
class AnyhooMockAuthService implements AnyhooAuthService {
  /// Default delay for login operations (1 second).
  final Duration loginDelay;

  /// Default delay for logout operations (500ms).
  final Duration logoutDelay;

  /// Default delay for refresh operations (500ms).
  final Duration refreshDelay;

  /// Optional validator function for login credentials.
  ///
  /// If provided, this function will be called to validate email/password.
  /// Should return true if credentials are valid, false otherwise.
  /// If null, any non-empty credentials will be accepted.
  final bool Function(String email, String password)? credentialValidator;

  /// Optional function to generate mock user data from email.
  ///
  /// If provided, this function will be used to generate user data during login.
  /// If null, a default mock user structure will be used.
  final Map<String, dynamic> Function(String email)? userDataGenerator;

  /// Current authenticated user, null if not logged in.
  Map<String, dynamic>? _currentUser;

  /// Emails registered through [createUserWithEmailAndPassword] in this instance.
  final Set<String> _registeredEmails = {};

  /// Stream controller for auth state changes.
  final StreamController<Map<String, dynamic>?> _authStateController =
      StreamController<Map<String, dynamic>?>.broadcast();

  @override
  Map<String, dynamic>? get currentUser => _currentUser;

  @override
  bool get isAuthenticated => currentUser != null;

  @override
  Stream<Map<String, dynamic>?> get authStateChanges {
    // Return a stream that starts with the current value, then continues with updates
    return Stream.multi((controller) {
      // Emit current value immediately
      controller.add(_currentUser);
      // Then listen to future changes
      _authStateController.stream.listen(
        controller.add,
        onError: controller.addError,
        onDone: controller.close,
        cancelOnError: false,
      );
    });
  }

  /// Emits the current user state to the stream.
  void _emitAuthState() {
    if (!_authStateController.isClosed) {
      _authStateController.add(_currentUser);
    }
  }

  /// Creates a mock authentication service.
  ///
  /// [loginDelay], [logoutDelay], and [refreshDelay] control simulation delays.
  /// [credentialValidator] can be used to validate test credentials.
  /// [userDataGenerator] can be used to customize mock user data.
  AnyhooMockAuthService({
    this.loginDelay = const Duration(seconds: 1),
    this.logoutDelay = const Duration(milliseconds: 500),
    this.refreshDelay = const Duration(milliseconds: 500),
    this.credentialValidator,
    this.userDataGenerator,
  });

  @override
  Future<void> loginWithEmailAndPassword(String email, String password) async {
    // Simulate API delay
    await Future.delayed(loginDelay);

    // Validate credentials
    if (email.isEmpty || password.isEmpty) {
      throw Exception('Email and password are required');
    }

    // Use custom validator if provided, otherwise accept any non-empty credentials
    if (credentialValidator != null && !credentialValidator!(email, password)) {
      throw Exception('Invalid email or password');
    }

    // Generate user data
    Map<String, dynamic> user;
    if (userDataGenerator != null) {
      user = userDataGenerator!(email);
    } else {
      // Default mock user data
      user = {
        'id': 'mock_user_${DateTime.now().millisecondsSinceEpoch}',
        'email': email,
        'displayName': email.split('@').first,
        'photoURL': null,
        'emailVerified': true,
        'isAnonymous': false,
        'providerIds': ['password'],
      };
    }

    _currentUser = user;
    _emitAuthState();
  }

  @override
  Future<void> createUserWithEmailAndPassword(String email, String password) async {
    await Future.delayed(loginDelay);

    if (!email.contains('@')) {
      throw const AnyhooAuthException('invalid-email');
    }
    if (password.length < 6) {
      throw const AnyhooAuthException('weak-password');
    }
    if (!_registeredEmails.add(email.toLowerCase())) {
      throw const AnyhooAuthException(AnyhooAuthException.emailAlreadyInUse);
    }

    _currentUser = userDataGenerator != null
        ? userDataGenerator!(email)
        : {
            'id': 'mock_user_${DateTime.now().millisecondsSinceEpoch}',
            'email': email,
            'displayName': '',
            'photoURL': null,
            'emailVerified': false,
            'isAnonymous': false,
            'providerIds': ['password'],
          };
    _emitAuthState();
  }

  /// Emails a password reset was requested for, oldest first.
  final List<String> passwordResetEmailsSent = [];

  @override
  Future<void> sendPasswordResetEmail(String email) async {
    await Future.delayed(loginDelay);
    if (!email.contains('@')) {
      throw const AnyhooAuthException('invalid-email');
    }
    passwordResetEmailsSent.add(email);
  }

  @override
  Future<void> loginWithGoogle() async {
    await Future.delayed(loginDelay);
    final user = {
      'id': 'mock_google_user_${DateTime.now().millisecondsSinceEpoch}',
      'email': 'google.user@example.com',
      'displayName': 'Google User',
      'photoURL': null,
      'emailVerified': true,
      'isAnonymous': false,
      'providerIds': ['google.com'],
    };
    _currentUser = user;
    _emitAuthState();
  }

  @override
  Future<void> loginWithApple() async {
    await Future.delayed(loginDelay);
    final user = {
      'id': 'mock_apple_user_${DateTime.now().millisecondsSinceEpoch}',
      'email': 'apple.user@example.com',
      'displayName': 'Apple User',
      'photoURL': null,
      'emailVerified': true,
      'isAnonymous': false,
      'providerIds': ['apple.com'],
    };
    _currentUser = user;
    _emitAuthState();
  }

  @override
  Future<void> loginWithAnonymous() async {
    await Future.delayed(loginDelay);
    final user = {
      'id': 'mock_anonymous_user_${DateTime.now().millisecondsSinceEpoch}',
      'email': '',
      'displayName': 'Anonymous User',
      'photoURL': null,
      'emailVerified': false,
      'isAnonymous': true,
      'providerIds': <String>[],
    };
    _currentUser = user;
    _emitAuthState();
  }

  @override
  Future<void> linkWithGoogle() => _link(email: 'google.user@example.com', providerId: 'google.com');

  @override
  Future<void> linkWithApple() => _link(email: 'apple.user@example.com', providerId: 'apple.com');

  @override
  Future<void> linkWithEmailAndPassword(String email, String password) async {
    if (password.length < 6) {
      throw const AnyhooAuthException('weak-password');
    }
    await _link(email: email, providerId: 'password');
  }

  Future<void> _link({required String email, required String providerId}) async {
    final user = _requireUser();
    await Future.delayed(loginDelay);
    final providers = (user['providerIds'] as List?)?.cast<String>() ?? const <String>[];
    _currentUser = {
      ...user,
      'email': email,
      'isAnonymous': false,
      'providerIds': [...providers, providerId],
    };
    _emitAuthState();
  }

  @override
  Future<void> logout() async {
    // Simulate API delay
    await Future.delayed(logoutDelay);
    _currentUser = null;
    _emitAuthState();
  }

  @override
  void setUser(Map<String, dynamic> user) {
    _currentUser = user;
    _emitAuthState();
  }

  @override
  void clearUser() {
    _currentUser = null;
    _emitAuthState();
  }

  @override
  Future<void> updateDisplayName(String displayName) async {
    final user = _requireUser();
    _currentUser = {...user, 'displayName': displayName};
    _emitAuthState();
  }

  @override
  Future<void> sendEmailVerification() async {
    final user = _requireUser();
    _currentUser = {...user, 'emailVerified': true};
    _emitAuthState();
  }

  @override
  Future<void> updatePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    _requireUser();
    if (currentPassword.isEmpty) {
      throw const AnyhooAuthException('wrong-password');
    }
    if (newPassword.length < 6) {
      throw const AnyhooAuthException('weak-password');
    }
  }

  @override
  Future<void> deleteAccount({String? currentPassword}) async {
    _requireUser();
    if (currentPassword != null && currentPassword.isEmpty) {
      throw const AnyhooAuthException('wrong-password');
    }
    _currentUser = null;
    _emitAuthState();
  }

  Map<String, dynamic> _requireUser() {
    final user = _currentUser;
    if (user == null) {
      throw const AnyhooAuthException('no-user');
    }
    return user;
  }

  /// Dispose the stream controller.
  ///
  /// Call this when the service is no longer needed to free resources.
  void dispose() {
    _authStateController.close();
  }
}
