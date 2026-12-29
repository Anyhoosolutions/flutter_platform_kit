import 'package:anyhoo_onboarding/src/onboarding_redirect.dart';

/// What an app's router guard should do about a signed-out user. Data, not routes: the package never names a route.
sealed class SignedOutRedirect {
  const SignedOutRedirect();
}

/// Let the navigation through.
final class SignedOutStay extends SignedOutRedirect {
  const SignedOutStay();
}

/// Send the user to the login page and carry [from] (a safe location, or null) along, so it can be restored after
/// sign-in.
final class SignedOutGoToLogin extends SignedOutRedirect {
  const SignedOutGoToLogin({this.from});

  final String? from;

  @override
  bool operator ==(Object other) => other is SignedOutGoToLogin && other.from == from;

  @override
  int get hashCode => Object.hash(SignedOutGoToLogin, from);

  @override
  String toString() => 'SignedOutGoToLogin(from: $from)';
}

/// Decides what the guard should do for a signed-out user. Call it from the app's own guard, when nobody is signed
/// in. It is the counterpart of [decideOnboardingRedirect], which handles signed-in users.
///
/// - [topIsLogin]: [SignedOutStay], the user is already where they should be.
/// - [location] is one of [publicPaths] (compared lower-case, without a trailing slash, ignoring the query):
///   [SignedOutStay]. [location] is where the user is heading: the incoming URL, or the live location.
/// - otherwise [SignedOutGoToLogin], with [location] as `from` if it is [safeRedirectTarget]. A null [location]
///   is not public.
///
/// [publicPaths] is the app's list, for example `{'/login', '/about'}`. [authFlowPaths] are never carried as
/// `from`, to avoid bouncing between pages.
SignedOutRedirect decideSignedOutRedirect({
  required bool topIsLogin,
  required String? location,
  Set<String> publicPaths = const {'/login'},
  Set<String> authFlowPaths = const {'/login', '/onboarding'},
}) {
  if (topIsLogin) return const SignedOutStay();
  if (location != null && _isPublic(location, publicPaths)) return const SignedOutStay();
  return SignedOutGoToLogin(from: safeRedirectTarget(location, authFlowPaths: authFlowPaths));
}

bool _isPublic(String location, Set<String> publicPaths) {
  final uri = Uri.tryParse(location);
  if (uri == null) return false;
  return publicPaths.map(normalizeRoutePath).contains(normalizeRoutePath(uri.path));
}
