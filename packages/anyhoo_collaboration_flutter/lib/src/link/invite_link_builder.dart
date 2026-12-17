/// Builds the link people share. The route is a parameter so this package does
/// not depend on any app's router.
class InviteLinkBuilder {
  const InviteLinkBuilder({
    required this.baseUrl,
    this.acceptInvitePath = defaultAcceptInvitePath,
  });

  /// Such as `https://app.example.com`. Set per flavor, for example with
  /// `String.fromEnvironment('INVITE_BASE_URL')`. Empty means not configured.
  final String baseUrl;

  /// The path of the accept-invite page for a code. Must match the app's route.
  final String Function(String code) acceptInvitePath;

  static String defaultAcceptInvitePath(String code) => '/invite/$code';

  /// Throws a [StateError] when no base URL is configured.
  Uri build(String code) {
    if (baseUrl.isEmpty) {
      throw StateError(
        'INVITE_BASE_URL is not configured. Build with --dart-define-from-file=config/<flavor>.json.',
      );
    }
    final base = baseUrl.endsWith('/')
        ? baseUrl.substring(0, baseUrl.length - 1)
        : baseUrl;
    return Uri.parse('$base${acceptInvitePath(code)}');
  }
}
