/// What an app's router guard should do about onboarding. Data, not routes: the package never names a route.
sealed class OnboardingRedirect {
  const OnboardingRedirect();
}

/// Do nothing about onboarding.
final class OnboardingStay extends OnboardingRedirect {
  const OnboardingStay();
}

/// Send the user to the onboarding page and carry [from] (a safe location, or null) along.
final class OnboardingGoToOnboarding extends OnboardingRedirect {
  const OnboardingGoToOnboarding({this.from});

  final String? from;

  @override
  bool operator ==(Object other) => other is OnboardingGoToOnboarding && other.from == from;

  @override
  int get hashCode => Object.hash(OnboardingGoToOnboarding, from);

  @override
  String toString() => 'OnboardingGoToOnboarding(from: $from)';
}

/// The user is done with login or onboarding: go home, or to [from] (a safe location) if it is not null.
final class OnboardingLeave extends OnboardingRedirect {
  const OnboardingLeave({this.from});

  final String? from;

  @override
  bool operator ==(Object other) => other is OnboardingLeave && other.from == from;

  @override
  int get hashCode => Object.hash(OnboardingLeave, from);

  @override
  String toString() => 'OnboardingLeave(from: $from)';
}

/// Decides what the guard should do about onboarding. Call it from the app's own guard.
///
/// - [signedIn] false: [OnboardingStay]. Sending signed-out users to login is the app's business.
/// - signed in but not [onboarded]: [OnboardingGoToOnboarding], unless the user is already on the onboarding
///   page ([topIsOnboarding]). [from] is the location the user was heading to (the login page's `from` when
///   [topIsLogin], otherwise the incoming or current location). It is only passed on when it is [safeRedirectTarget].
/// - signed in and onboarded, on the login or onboarding page: [OnboardingLeave] with the safe [from]
///   (the `from` carried by that page).
/// - otherwise [OnboardingStay].
OnboardingRedirect decideOnboardingRedirect({
  required bool signedIn,
  required bool onboarded,
  required bool topIsLogin,
  required bool topIsOnboarding,
  String? from,
  Set<String> authFlowPaths = const {'/login', '/onboarding'},
}) {
  if (!signedIn) return const OnboardingStay();

  if (!onboarded) {
    if (topIsOnboarding) return const OnboardingStay();
    return OnboardingGoToOnboarding(from: safeRedirectTarget(from, authFlowPaths: authFlowPaths));
  }

  if (topIsLogin || topIsOnboarding) {
    return OnboardingLeave(from: safeRedirectTarget(from, authFlowPaths: authFlowPaths));
  }
  return const OnboardingStay();
}

/// Returns [from] if it is a same-app path the user can safely be sent to, otherwise null.
///
/// It must start with `/`, not `//`, contain no backslash, have no scheme or authority, and not be one of
/// [authFlowPaths] (compared lower-case, without a trailing slash), or the user would bounce between pages.
String? safeRedirectTarget(String? from, {Set<String> authFlowPaths = const {'/login', '/onboarding'}}) {
  if (from == null || !from.startsWith('/') || from.startsWith('//') || from.contains(r'\')) return null;
  final uri = Uri.tryParse(from);
  if (uri == null || uri.hasScheme || uri.hasAuthority) return null;
  if (authFlowPaths.contains(normalizeRoutePath(uri.path))) return null;
  return from;
}

/// Lower-cases [path] and drops a trailing slash (not for `/`). Internal: not exported.
String normalizeRoutePath(String path) {
  final lower = path.toLowerCase();
  return lower.length > 1 && lower.endsWith('/') ? lower.substring(0, lower.length - 1) : lower;
}
