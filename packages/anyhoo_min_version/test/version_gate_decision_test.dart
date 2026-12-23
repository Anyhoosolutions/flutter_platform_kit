import 'package:anyhoo_min_version/anyhoo_min_version.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const allowed = VersionGateStatus.allowed;
  const recommended = VersionGateStatus.updateRecommended;
  const required = VersionGateStatus.updateRequired;

  // current, min, recommended, expected
  final cases = <(String, String?, String?, VersionGateStatus)>[
    ('1.4.0', '1.4.0', null, allowed),
    ('1.3.9', '1.4.0', null, required),
    ('1.10.0', '1.9.0', null, allowed), // numeric, not string, compare
    ('1.9.0', '1.10.0', null, required),
    ('2.0.0', '1.99.99', null, allowed),
    ('1.4.0', '1.4.1', '1.5.0', required), // min beats recommended
    ('1.4.0', '1.3.0', '1.5.0', recommended),
    ('1.5.0', '1.3.0', '1.5.0', allowed),
    ('1.4.0+46', '1.4.0', null, allowed), // build metadata ignored
    ('1.3.0+99', '1.4.0', null, required),
    (
      '1.4.0-beta.1',
      '1.4.0',
      null,
      allowed,
    ), // pre-release counts as its release
    ('1.4.0', '1.4.0-beta', null, allowed),
    (' 1.4.0 ', ' 1.4.0 ', null, allowed), // whitespace
    (' 1.3.0 ', ' 1.4.0 ', null, required),
    ('v1.2.0', 'v1.3.0', null, required),
    ('1.2', '1.3', null, required), // two parts
    // Fail open.
    ('1.0.0', null, null, allowed),
    ('1.0.0', '', '', allowed),
    ('1.0.0', '   ', null, allowed),
    ('1.0.0', 'banana', null, allowed),
    ('1.0.0', '1.x', null, allowed),
    ('1.0.0', '1', null, allowed),
    ('1.0.0', '-1.0.0', null, allowed),
    ('1.0.0', '1.0.0.0', null, allowed),
    ('1.0.0', '99999999999999999999.0.0', null, allowed),
    (
      '1.0.0',
      'banana',
      '2.0.0',
      recommended,
    ), // bad min does not hide a good recommended
    ('1.0.0', '2.0.0', 'banana', required),
    // Dev and unparsable builds are never blocked.
    ('dev', '99.0.0', '99.0.0', allowed),
    ('', '99.0.0', null, allowed),
    ('unknown', '1.0.0', null, allowed),
  ];

  for (final (current, min, rec, expected) in cases) {
    test('current "$current", min "$min", recommended "$rec" -> $expected', () {
      expect(
        decideVersionGate(current: current, min: min, recommended: rec),
        expected,
      );
    });
  }

  test('parseVersion', () {
    expect(parseVersion('1.2.3'), const ParsedVersion(1, 2, 3));
    expect(parseVersion('1.2'), const ParsedVersion(1, 2, 0));
    expect(parseVersion('1.2.3-rc.1+7'), const ParsedVersion(1, 2, 3));
    expect(parseVersion(null), isNull);
    expect(parseVersion('dev'), isNull);
  });
}
