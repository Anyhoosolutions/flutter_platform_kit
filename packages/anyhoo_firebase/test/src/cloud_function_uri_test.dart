import 'package:anyhoo_firebase/anyhoo_firebase.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('points at the functions emulator with the project, region and function name', () {
    final uri = cloudFunctionUri(
      functionName: 'parse-and-save',
      useEmulator: true,
      emulatorPort: 5001,
      emulatorProjectId: 'demo-app',
    );

    expect(
      uri.toString(),
      'http://127.0.0.1:5001/demo-app/us-central1/parse-and-save',
    );
  });

  test('the emulator host and region can be changed', () {
    final uri = cloudFunctionUri(
      functionName: 'f',
      useEmulator: true,
      emulatorPort: 5001,
      emulatorProjectId: 'demo-app',
      emulatorHost: '10.0.2.2',
      region: 'europe-west1',
    );

    expect(uri.toString(), 'http://10.0.2.2:5001/demo-app/europe-west1/f');
  });

  test('the emulator needs a port and a project id', () {
    expect(
      () => cloudFunctionUri(functionName: 'f', useEmulator: true),
      throwsArgumentError,
    );
  });

  test('uses the deployed URL when not on the emulator', () {
    final uri = cloudFunctionUri(
      functionName: 'f',
      useEmulator: false,
      deployedUrl: 'https://f-abc-uc.a.run.app',
    );

    expect(uri.toString(), 'https://f-abc-uc.a.run.app');
  });

  test('a missing deployed URL throws a StateError that names the setting', () {
    expect(
      () => cloudFunctionUri(
        functionName: 'f',
        useEmulator: false,
        deployedUrlName: 'PARSE_URL',
      ),
      throwsA(
        isA<StateError>().having(
          (e) => e.message,
          'message',
          contains('PARSE_URL'),
        ),
      ),
    );
  });
}
