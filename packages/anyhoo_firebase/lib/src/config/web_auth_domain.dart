/// Picks the `authDomain` for a web build, so Google sign-in works on both `<project>.web.app` and
/// `<project>.firebaseapp.com`.
///
/// Firebase Auth runs its popup and redirect handler on `authDomain`. Keeping it on the host the page is served from
/// avoids cross-origin storage problems. Use it in the app's generated web options:
///
/// ```dart
/// authDomain: webAuthDomain(projectId: 'myapp-1234'),
/// ```
///
/// - If [host] is `<projectId>.web.app`, `<projectId>.firebaseapp.com` or one of [extraHosts]: [host].
/// - Otherwise `<projectId>.firebaseapp.com`. For a custom domain this works with popup sign-in as long as the
///   domain is under Authentication > Settings > Authorized domains. Add the domain to [extraHosts] only if
///   Firebase Hosting serves it (it then provides `/__/auth/handler`) and the OAuth client allows
///   `https://<domain>/__/auth/handler`; that is what sign-in by redirect needs.
///
/// [host] defaults to the host of the page, `Uri.base.host`. Pass it in tests. [fallbackDomain] replaces
/// `<projectId>.firebaseapp.com` as the fallback (and as a known host) for a project whose Auth domain is named
/// differently.
String webAuthDomain({
  required String projectId,
  Set<String> extraHosts = const {},
  String? host,
  String? fallbackDomain,
}) {
  final fallback = fallbackDomain ?? '$projectId.firebaseapp.com';
  final current = (host ?? Uri.base.host).toLowerCase();
  final known = {
    '$projectId.web.app',
    '$projectId.firebaseapp.com',
    fallback,
    ...extraHosts.map((h) => h.toLowerCase()),
  };
  return known.contains(current) ? current : fallback;
}
