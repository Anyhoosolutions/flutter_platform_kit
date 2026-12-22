import 'dart:convert';

import 'package:anyhoo_functions_core/anyhoo_functions_core.dart';
import 'package:anyhoo_models/anyhoo_models.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shelf/shelf.dart';

void main() {
  test('without a stamp the AppVersion defaults apply', () {
    final version = deployedAppVersion(const {});
    expect(version.version, const AppVersion().version);
    expect(version.commitHash, const AppVersion().commitHash);
    expect(version.buildNumber, '');
    expect(version.dirty, isFalse);
  });

  test('the stamp fills every field', () {
    final version = deployedAppVersion(const {
      'APP_VERSION': '1.2.3',
      'APP_BUILD_NUMBER': '45',
      'APP_BUILD_DATE': '2026-12-21',
      'APP_COMMIT': 'abcdef123',
      'APP_COMMIT_SHORT': 'abcdef1',
      'APP_BRANCH': 'main',
      'APP_FLAVOR': 'prod',
      'APP_RELEASE_ID': 'deployed/backend/prod/1.2.3+45',
      'APP_DIRTY': 'true',
    });
    expect(version.toJson(), {
      'version': '1.2.3',
      'buildNumber': '45',
      'buildDate': '2026-12-21',
      'commitHash': 'abcdef123',
      'commitHashShort': 'abcdef1',
      'branch': 'main',
      'flavor': 'prod',
      'releaseId': 'deployed/backend/prod/1.2.3+45',
      'dirty': true,
    });
  });

  test('the handler answers 200 with the version as JSON, readable by AppVersion.fromJson', () async {
    final handler = appVersionHandler(const {'APP_VERSION': '1.2.3', 'APP_DIRTY': 'true'});
    final response = await handler(Request('GET', Uri.parse('http://localhost/getAppVersion')));
    expect(response.statusCode, 200);
    expect(response.headers['content-type'], 'application/json');
    final parsed = AppVersion.fromJson(jsonDecode(await response.readAsString()) as Map<String, dynamic>);
    expect(parsed.version, '1.2.3');
    expect(parsed.dirty, isTrue);
  });

  test('AppVersion.fromJson falls back to defaults for missing or mistyped fields', () {
    final parsed = AppVersion.fromJson({'version': 3, 'dirty': 'yes'});
    expect(parsed.version, const AppVersion().version);
    expect(parsed.dirty, isFalse);
  });
}
