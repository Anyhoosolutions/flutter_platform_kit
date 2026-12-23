import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';

import 'min_version_config.dart';

/// Opens [uri]; returns false if nothing could handle it. Replace in tests.
typedef UrlOpener = Future<bool> Function(Uri uri);

Future<bool> _defaultOpener(Uri uri) async {
  try {
    return await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (_) {
    return false;
  }
}

/// Where to send the user to update. The app supplies its own ids; they cannot be tested before the app is
/// published.
class StoreLinks {
  const StoreLinks({this.androidPackage, this.appleId});

  /// The Android application id, `com.example.app`.
  final String? androidPackage;

  /// The numeric App Store id, `1234567890`.
  final String? appleId;

  /// Links to try in order for [platform]. The first that opens wins. Empty when the app has given no id.
  List<Uri> candidates(MinVersionPlatform platform, {String? override}) {
    final custom = override == null ? null : Uri.tryParse(override);
    return [
      if (custom != null && custom.hasScheme) custom,
      ...switch (platform) {
        MinVersionPlatform.android when androidPackage != null => [
          Uri.parse('market://details?id=$androidPackage'),
          Uri.parse(
            'https://play.google.com/store/apps/details?id=$androidPackage',
          ),
        ],
        MinVersionPlatform.ios when appleId != null => [
          Uri.parse('https://apps.apple.com/app/id$appleId'),
        ],
        _ => const <Uri>[],
      },
    ];
  }

  /// Tries each candidate in order. Returns whether one opened.
  Future<bool> open(
    MinVersionPlatform platform, {
    String? override,
    @visibleForTesting UrlOpener? opener,
  }) async {
    final open = opener ?? _defaultOpener;
    for (final uri in candidates(platform, override: override)) {
      if (await open(uri)) return true;
    }
    return false;
  }
}
