import 'package:anyhoo_deploy/anyhoo_deploy.dart';
import 'package:test/test.dart';

void main() {
  group('AppVersion', () {
    test('parses and prints', () {
      expect(AppVersion.parse('1.2.3+45').toString(), '1.2.3+45');
      expect(AppVersion.parse('1.2.3-beta.1').name, '1.2.3-beta.1');
      expect(AppVersion.tryParse('1.2'), isNull);
      expect(AppVersion.tryParse('v1.2.3'), isNull);
    });

    test('bump resets lower parts and drops pre-release', () {
      final v = AppVersion.parse('1.4.7-rc.1+9');
      expect(v.bump(BumpKind.patch).toString(), '1.4.8+9');
      expect(v.bump(BumpKind.minor).toString(), '1.5.0+9');
      expect(v.bump(BumpKind.major).toString(), '2.0.0+9');
    });
  });

  group('pubspec version line', () {
    const pubspec = '''
name: app
# keep me
version: 0.0.1+95
environment:
  sdk: ^3.9.0
''';
    test('reads', () {
      expect(readPubspecVersion(pubspec), AppVersion.parse('0.0.1+95'));
    });
    test('writes without touching anything else', () {
      final out = writePubspecVersion(pubspec, AppVersion.parse('0.1.0+95'));
      expect(out, pubspec.replaceFirst('0.0.1+95', '0.1.0+95'));
    });
    test('ignores indented version keys', () {
      expect(() => readPubspecVersion('dependencies:\n  version: 1.0.0\n'),
          throwsFormatException);
    });
  });

  group('resolveMobileBuildNumber', () {
    test('latest wins over pubspec', () {
      final n = resolveMobileBuildNumber(pubspecBuild: 95, latestRemote: 120);
      expect(n.value, 121);
      expect(n.source, BuildNumberSource.appDistribution);
    });
    test('pubspec wins when higher', () {
      expect(
          resolveMobileBuildNumber(pubspecBuild: 200, latestRemote: 120).value,
          201);
    });
    test('explicit must beat latest', () {
      expect(
          () => resolveMobileBuildNumber(
              pubspecBuild: 1, latestRemote: 120, explicit: 120),
          throwsA(isA<BuildNumberException>()));
      expect(
          resolveMobileBuildNumber(
                  pubspecBuild: 1, latestRemote: 120, explicit: 130)
              .value,
          130);
    });
    test('failed lookup falls back with a warning', () {
      final n = resolveMobileBuildNumber(pubspecBuild: 95, runNumber: 7);
      expect(n.value, 102);
      expect(n.source, BuildNumberSource.fallback);
      expect(n.warning, isNotNull);
    });
    test('failed lookup keeps explicit, warns', () {
      final n = resolveMobileBuildNumber(pubspecBuild: 95, explicit: 150);
      expect(n.value, 150);
      expect(n.warning, isNotNull);
    });
  });

  group('web identifiers', () {
    final when = DateTime.utc(2026, 12, 7, 5, 9, 33);
    test('release id is UTC minute + commit', () {
      expect(webReleaseId(when, 'abc1234'), '202612070509.abc1234');
    });
    test('version label keeps the semver', () {
      expect(webVersionLabel(AppVersion.parse('1.2.3+99'), when, 'abc1234'),
          '1.2.3+202612070509.abc1234');
    });
  });
}
