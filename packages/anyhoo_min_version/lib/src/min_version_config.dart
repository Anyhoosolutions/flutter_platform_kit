import 'package:flutter/foundation.dart';

/// The platforms that can have their own minimum version.
enum MinVersionPlatform {
  android,
  ios,
  web,
  other;

  /// The platform the app is running on now.
  static MinVersionPlatform get current {
    if (kIsWeb) return web;
    return switch (defaultTargetPlatform) {
      TargetPlatform.android => android,
      TargetPlatform.iOS => ios,
      _ => other,
    };
  }
}

/// The Remote Config keys the gate reads.
abstract final class MinVersionKeys {
  static const minVersion = 'min_version';
  static const recommendedVersion = 'recommended_version';
  static const minVersionAndroid = 'min_version_android';
  static const minVersionIos = 'min_version_ios';
  static const minVersionWeb = 'min_version_web';
  static const updateUrlAndroid = 'update_url_android';
  static const updateUrlIos = 'update_url_ios';

  /// Defaults to put in the Remote Config defaults (and in `remoteconfig.template.json`): all empty, meaning no
  /// minimum.
  static const Map<String, String> defaults = {
    minVersion: '',
    recommendedVersion: '',
    minVersionAndroid: '',
    minVersionIos: '',
    minVersionWeb: '',
    updateUrlAndroid: '',
    updateUrlIos: '',
  };
}

/// The gate's settings, read from Remote Config values for one [platform].
class MinVersionConfig {
  const MinVersionConfig({this.min, this.recommended, this.updateUrl});

  /// Reads the values. Blank strings become null.
  factory MinVersionConfig.fromValues(
    Map<String, String> values, {
    required MinVersionPlatform platform,
  }) {
    String? read(String key) {
      final value = values[key]?.trim();
      return value == null || value.isEmpty ? null : value;
    }

    final override = switch (platform) {
      MinVersionPlatform.android => read(MinVersionKeys.minVersionAndroid),
      MinVersionPlatform.ios => read(MinVersionKeys.minVersionIos),
      MinVersionPlatform.web => read(MinVersionKeys.minVersionWeb),
      MinVersionPlatform.other => null,
    };
    final url = switch (platform) {
      MinVersionPlatform.android => read(MinVersionKeys.updateUrlAndroid),
      MinVersionPlatform.ios => read(MinVersionKeys.updateUrlIos),
      _ => null,
    };
    return MinVersionConfig(
      min: override ?? read(MinVersionKeys.minVersion),
      recommended: read(MinVersionKeys.recommendedVersion),
      updateUrl: url,
    );
  }

  final String? min;
  final String? recommended;

  /// The store link set in Remote Config for this platform, if any. It wins over the app's own `StoreLinks`.
  final String? updateUrl;
}
