import 'package:anyhoo_app_check/anyhoo_app_check.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockAppCheckPlatform extends Mock implements AppCheckPlatform {}

void main() {
  late MockAppCheckPlatform platform;

  setUp(() => platform = MockAppCheckPlatform());

  test('returns the token', () async {
    when(() => platform.getToken()).thenAnswer((_) async => 'abc');

    expect(await appCheckToken(platform: platform), 'abc');
  });

  test('null or empty token is null', () async {
    when(() => platform.getToken()).thenAnswer((_) async => null);
    expect(await appCheckToken(platform: platform), isNull);

    when(() => platform.getToken()).thenAnswer((_) async => '');
    expect(await appCheckToken(platform: platform), isNull);
  });

  test('a failing token fetch is null, never thrown', () async {
    when(() => platform.getToken()).thenThrow(Exception('no network'));

    expect(await appCheckToken(platform: platform), isNull);
  });

  test('headers carry the token, or are empty without one', () async {
    when(() => platform.getToken()).thenAnswer((_) async => 'abc');
    expect(await appCheckHeaders(platform: platform), {'X-Firebase-AppCheck': 'abc'});

    when(() => platform.getToken()).thenAnswer((_) async => null);
    expect(await appCheckHeaders(platform: platform), isEmpty);
  });
}
