/// Strings for [AboutPage]. All required, so a string added later fails to compile in apps until mapped.
class AboutStrings {
  const AboutStrings({
    required this.header,
    required this.versionLabel,
    required this.buildDateLabel,
    required this.licenses,
    required this.debugTools,
    required this.debugUnlocked,
    required this.debugUnavailable,
  });

  final String header;
  final String versionLabel;
  final String buildDateLabel;

  /// The button that opens Flutter's license page.
  final String licenses;

  /// The entry that opens the debug page, shown once it is unlocked.
  final String debugTools;

  /// Snackbar shown when the seventh tap on the version unlocks the debug entry.
  final String debugUnlocked;

  /// Snackbar shown when the version is tapped repeatedly but debug tools are not available to this user.
  final String debugUnavailable;
}

/// Strings for [DebugPage].
class DebugStrings {
  const DebugStrings({
    required this.title,
    required this.versionLabel,
    required this.commitHashLabel,
    required this.branchLabel,
    required this.backendTitle,
    required this.backendLoading,
    required this.backendUnavailable,
    required this.backendNotConfigured,
    required this.backendSameCommit,
    required this.backendOtherCommit,
    required this.copyDebugInfo,
    required this.copied,
  });

  final String title;
  final String versionLabel;
  final String commitHashLabel;
  final String branchLabel;
  final String backendTitle;
  final String backendLoading;
  final String backendUnavailable;
  final String backendNotConfigured;
  final String backendSameCommit;
  final String backendOtherCommit;
  final String copyDebugInfo;
  final String copied;
}
