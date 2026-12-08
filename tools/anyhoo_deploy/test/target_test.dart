import 'package:anyhoo_deploy/anyhoo_deploy.dart';
import 'package:test/test.dart';

void main() {
  test('suggests the closest target for a misspelling', () {
    expect(DeployTarget.suggest('androd'), 'android');
    expect(DeployTarget.suggest('Web'), 'web');
    expect(DeployTarget.suggest('remotconfig'), 'remoteconfig');
    expect(DeployTarget.suggest('macosTestflght'), 'macosTestflight');
    expect(DeployTarget.suggest('banana'), isNull);
    expect(DeployTarget.didYouMean('androd'), " Did you mean 'android'?");
    expect(DeployTarget.didYouMean('banana'), '');
  });
}
