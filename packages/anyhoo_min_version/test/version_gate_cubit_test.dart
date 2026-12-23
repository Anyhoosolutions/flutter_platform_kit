import 'package:anyhoo_min_version/anyhoo_min_version.dart';
import 'package:anyhoo_remote_config/anyhoo_remote_config.dart';
import 'package:flutter_test/flutter_test.dart';

Future<VersionGateCubit> make(
  FakeAnyhooRemoteConfigService service, {
  String version = '1.0.0',
  MinVersionPlatform platform = MinVersionPlatform.android,
  bool enforceOnWeb = false,
}) async {
  final cubit = VersionGateCubit(
    service: service,
    currentVersion: version,
    platform: platform,
    enforceOnWeb: enforceOnWeb,
  );
  await cubit.settled;
  return cubit;
}

void main() {
  late FakeAnyhooRemoteConfigService service;
  setUp(() => service = FakeAnyhooRemoteConfigService());

  test('allowed with no config', () async {
    final cubit = await make(service);
    expect(cubit.state.status, VersionGateStatus.allowed);
  });

  test('required from the start when below the minimum', () async {
    service = FakeAnyhooRemoteConfigService(values: {'min_version': '2.0.0'});
    final cubit = await make(service);
    expect(cubit.state.status, VersionGateStatus.updateRequired);
  });

  test('follows the update stream both ways', () async {
    final cubit = await make(service);
    service.update({'min_version': '2.0.0'});
    await pumpEventQueue();
    await cubit.settled;
    expect(cubit.state.status, VersionGateStatus.updateRequired);

    service.update({'min_version': '1.0.0'});
    await pumpEventQueue();
    await cubit.settled;
    expect(cubit.state.status, VersionGateStatus.allowed);
  });

  test('bad values fail open', () async {
    service = FakeAnyhooRemoteConfigService(
      values: {'min_version': 'oops', 'recommended_version': '??'},
    );
    final cubit = await make(service);
    expect(cubit.state.status, VersionGateStatus.allowed);
  });

  test('a dev build is never blocked', () async {
    service = FakeAnyhooRemoteConfigService(values: {'min_version': '99.0.0'});
    final cubit = await make(service, version: 'dev');
    expect(cubit.state.status, VersionGateStatus.allowed);
  });

  test('uses the platform override and update url', () async {
    service = FakeAnyhooRemoteConfigService(
      values: {
        'min_version': '0.1.0',
        'min_version_ios': '3.0.0',
        'update_url_ios': 'https://x.test',
      },
    );
    final android = await make(service);
    expect(android.state.status, VersionGateStatus.allowed);
    final ios = await make(service, platform: MinVersionPlatform.ios);
    expect(ios.state.status, VersionGateStatus.updateRequired);
    expect(ios.state.updateUrl, 'https://x.test');
  });

  test(
    'web is not blocked unless the app opts in, but still gets the banner',
    () async {
      service = FakeAnyhooRemoteConfigService(
        values: {'min_version': '2.0.0', 'recommended_version': '1.5.0'},
      );
      final web = await make(service, platform: MinVersionPlatform.web);
      expect(web.state.status, VersionGateStatus.updateRecommended);
      final enforced = await make(
        service,
        platform: MinVersionPlatform.web,
        enforceOnWeb: true,
      );
      expect(enforced.state.status, VersionGateStatus.updateRequired);
    },
  );

  test(
    'the banner can be dismissed and stays dismissed across updates',
    () async {
      service = FakeAnyhooRemoteConfigService(
        values: {'recommended_version': '2.0.0'},
      );
      final cubit = await make(service);
      expect(cubit.state.status, VersionGateStatus.updateRecommended);
      expect(cubit.state.recommendedDismissed, isFalse);
      cubit.dismissRecommended();
      expect(cubit.state.recommendedDismissed, isTrue);
      service.update({'recommended_version': '2.0.0', 'unrelated': 'x'});
      await pumpEventQueue();
      await cubit.settled;
      expect(cubit.state.recommendedDismissed, isTrue);
    },
  );

  test('onResumed refreshes and re-evaluates', () async {
    final cubit = await make(service);
    await cubit.onResumed();
    expect(service.refreshCount, 1);
    expect(cubit.state.status, VersionGateStatus.allowed);
  });

  test('a failing read keeps the last state instead of blocking', () async {
    final failing = _FailingService({'min_version': '2.0.0'});
    final cubit = await make(failing);
    expect(cubit.state.status, VersionGateStatus.updateRequired);
    failing.fail = true;
    failing.update({'min_version': '3.0.0'});
    await pumpEventQueue();
    await cubit.settled;
    expect(cubit.state.status, VersionGateStatus.updateRequired);

    final fresh = await make(_FailingService({})..fail = true);
    expect(fresh.state.status, VersionGateStatus.allowed);
  });
}

class _FailingService extends FakeAnyhooRemoteConfigService {
  _FailingService(Map<String, String> values) : super(values: values);
  bool fail = false;

  @override
  Future<Map<String, String>> getAll() =>
      fail ? Future.error(StateError('offline')) : super.getAll();
}
