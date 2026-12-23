import 'package:anyhoo_min_version/anyhoo_min_version.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const values = {
    'min_version': '1.0.0',
    'recommended_version': '1.2.0',
    'min_version_android': '1.1.0',
    'min_version_web': '1.3.0',
    'update_url_android': ' https://example.com/a ',
    'update_url_ios': '',
  };

  test('a platform override beats min_version', () {
    expect(
      MinVersionConfig.fromValues(
        values,
        platform: MinVersionPlatform.android,
      ).min,
      '1.1.0',
    );
    expect(
      MinVersionConfig.fromValues(values, platform: MinVersionPlatform.web).min,
      '1.3.0',
    );
  });

  test('falls back to min_version and treats blanks as null', () {
    final ios = MinVersionConfig.fromValues(
      values,
      platform: MinVersionPlatform.ios,
    );
    expect(ios.min, '1.0.0');
    expect(ios.updateUrl, isNull);
    expect(ios.recommended, '1.2.0');
  });

  test('trims the update url', () {
    expect(
      MinVersionConfig.fromValues(
        values,
        platform: MinVersionPlatform.android,
      ).updateUrl,
      'https://example.com/a',
    );
  });

  test('empty values mean no minimum', () {
    final config = MinVersionConfig.fromValues(
      const {},
      platform: MinVersionPlatform.android,
    );
    expect(config.min, isNull);
    expect(config.recommended, isNull);
  });

  test('StoreLinks candidates and fallback', () async {
    const links = StoreLinks(androidPackage: 'com.example.app', appleId: '42');
    expect(
      links.candidates(MinVersionPlatform.android).map((u) => u.toString()),
      [
        'market://details?id=com.example.app',
        'https://play.google.com/store/apps/details?id=com.example.app',
      ],
    );
    expect(
      links.candidates(MinVersionPlatform.ios).single.toString(),
      'https://apps.apple.com/app/id42',
    );
    expect(links.candidates(MinVersionPlatform.web), isEmpty);
    expect(const StoreLinks().candidates(MinVersionPlatform.android), isEmpty);
    expect(
      links
          .candidates(MinVersionPlatform.ios, override: 'https://x.test/y')
          .first
          .toString(),
      'https://x.test/y',
    );

    final tried = <Uri>[];
    final ok = await links.open(
      MinVersionPlatform.android,
      opener: (uri) async {
        tried.add(uri);
        return uri.scheme == 'https';
      },
    );
    expect(ok, isTrue);
    expect(tried, hasLength(2));
    expect(
      await links.open(MinVersionPlatform.android, opener: (_) async => false),
      isFalse,
    );
  });
}
