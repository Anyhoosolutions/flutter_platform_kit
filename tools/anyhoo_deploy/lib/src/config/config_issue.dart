/// One problem found while reading `.anyhoo/deploy.yaml`.
class ConfigIssue {
  const ConfigIssue(this.path, this.message);

  /// Dotted location, e.g. `flavors.prod.android.firebase_app_id`.
  final String path;
  final String message;

  @override
  String toString() => path.isEmpty ? message : '$path: $message';
}

/// Thrown when the config file cannot be used. Carries every issue found, not
/// just the first, so one run is enough to fix a file.
class ConfigException implements Exception {
  ConfigException(this.issues);

  final List<ConfigIssue> issues;

  @override
  String toString() =>
      'Invalid deploy config:\n${issues.map((i) => '  - $i').join('\n')}';
}

/// Value that scaffolding tools leave behind for a human to complete.
const String fillInPlaceholder = '<FILL_IN>';
