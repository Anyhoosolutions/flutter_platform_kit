import 'package:anyhoo_deploy/anyhoo_deploy.dart';
import 'package:test/test.dart';

void main() {
  final config = DeployConfig.load('example/deploy.yaml');

  group('TagTrigger.tryParse', () {
    test('plain v tag targets everything', () {
      final t = TagTrigger.tryParse('v1.2.3')!;
      expect(t.only, isNull);
      expect(t.version.name, '1.2.3');
      expect(t.version.build, isNull);
    });
    test('platform prefix and explicit build', () {
      final t = TagTrigger.tryParse('ios_v1.2.3+99')!;
      expect(t.only, DeployTarget.ios);
      expect(t.version.build, 99);
    });
    test('remoteconfig prefix', () {
      expect(TagTrigger.tryParse('remoteconfig_v1.0.0')!.only,
          DeployTarget.remoteconfig);
    });
    test('prereleases are fine', () {
      expect(TagTrigger.tryParse('web_v2.0.0-beta.1')!.version.preRelease,
          'beta.1');
    });
    test('record tags and junk are not triggers', () {
      expect(TagTrigger.tryParse('deployed/android/prod/1.2.3+45'), isNull);
      expect(TagTrigger.tryParse('release-1.2.3'), isNull);
      expect(TagTrigger.tryParse('v1.2'), isNull);
      expect(TagTrigger.tryParse('desktop_v1.2.3'), isNull);
    });
  });

  group('deploymentsFor', () {
    test('v tag deploys all tag_deploys', () {
      expect(TagTrigger.tryParse('v1.0.0')!.deploymentsFor(config).length, 3);
    });
    test('platform tag deploys only that platform', () {
      expect(TagTrigger.tryParse('android_v1.0.0')!.deploymentsFor(config),
          [const TagDeploy(DeployTarget.android, 'prod')]);
    });
    test('platform with no entry fails loudly', () {
      expect(
          () => TagTrigger.tryParse('backend_v1.0.0')!.deploymentsFor(config),
          throwsStateError);
    });
  });

  test('record tags never look like triggers', () {
    final name =
        recordTagName(DeployTarget.web, 'prod', '1.2.3+202612070509.abc1234');
    expect(name, 'deployed/web/prod/1.2.3+202612070509.abc1234');
    expect(TagTrigger.tryParse(name), isNull);
    expect(recordTagPattern(DeployTarget.web, 'prod'), 'deployed/web/prod/*');
  });
}
