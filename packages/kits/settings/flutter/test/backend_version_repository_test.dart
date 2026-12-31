import 'dart:async';
import 'dart:convert';

import 'package:anyhoo_settings/anyhoo_settings.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  final uri = Uri.parse('https://getappversion-abc.a.run.app');

  BackendVersionRepository repo(MockClientHandler handler, {Duration? timeout}) => BackendVersionRepository(
    endpoint: uri,
    client: MockClient(handler),
    timeout: timeout ?? const Duration(seconds: 5),
  );

  Matcher failsWith(BackendVersionFailure failure) =>
      throwsA(isA<BackendVersionException>().having((e) => e.failure, 'failure', failure));

  test('parses what the function returns', () async {
    final v = await repo(
      (request) async => http.Response(
        jsonEncode({'version': '1.2.3', 'commitHash': 'abc', 'branch': 'main', 'buildDate': '2026-12-01'}),
        200,
      ),
    ).fetch();
    expect(v.version, '1.2.3');
    expect(v.commitHash, 'abc');
    expect(v.branch, 'main');
    expect(v.buildDate, '2026-12-01');
  });

  test('a field the function leaves out is empty', () async {
    final v = await repo((request) async => http.Response(jsonEncode({'version': '1.0.0'}), 200)).fetch();
    expect(v.commitHash, '');
  });

  test('a missing URL is reported as not configured, and has no loader', () async {
    final r = BackendVersionRepository(endpoint: null);
    expect(r.loader, isNull);
    await expectLater(r.fetch(), failsWith(BackendVersionFailure.notConfigured));
  });

  test('loader fetches when there is an endpoint', () async {
    final r = repo((request) async => http.Response(jsonEncode({'version': '2.0.0'}), 200));
    expect((await r.loader!()).version, '2.0.0');
  });

  test('a server error is reported as unavailable', () async {
    await expectLater(
      repo((request) async => http.Response('nope', 500)).fetch(),
      failsWith(BackendVersionFailure.unavailable),
    );
  });

  test('a body that is not a JSON object is reported as unavailable', () async {
    await expectLater(
      repo((request) async => http.Response('[]', 200)).fetch(),
      failsWith(BackendVersionFailure.unavailable),
    );
  });

  test('a network error is reported as unavailable', () async {
    await expectLater(
      repo((request) async => throw http.ClientException('offline')).fetch(),
      failsWith(BackendVersionFailure.unavailable),
    );
  });

  test('a slow backend times out as unavailable', () async {
    await expectLater(
      repo((request) => Completer<http.Response>().future, timeout: const Duration(milliseconds: 20)).fetch(),
      failsWith(BackendVersionFailure.unavailable),
    );
  });
}
