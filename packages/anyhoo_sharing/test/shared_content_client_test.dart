import 'dart:async';
import 'dart:convert';

import 'package:anyhoo_sharing/anyhoo_sharing.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  final cloud = Uri.parse('https://save-abc-uc.a.run.app');
  const request = SharedContentRequest(url: 'https://example.com/a');

  SharedContentClient clientFor(
    MockClient mock, {
    Uri? endpoint,
    Future<String?> Function()? idToken,
    Duration timeout = const Duration(seconds: 5),
  }) => SharedContentClient(
    endpoint: endpoint ?? cloud,
    idToken: idToken ?? () async => 'token-1',
    client: mock,
    timeout: timeout,
  );

  test(
    'posts the request as JSON with the bearer token and returns the answer',
    () async {
      late http.Request sent;
      final client = clientFor(
        MockClient((r) async {
          sent = r;
          return http.Response('{"id":"1"}', 200);
        }),
      );

      final result = await client.save(request);

      expect(sent.method, 'POST');
      expect(sent.url, cloud);
      expect(sent.headers['authorization'], 'Bearer token-1');
      expect(sent.headers['content-type'], contains('application/json'));
      expect(jsonDecode(sent.body), {'url': 'https://example.com/a'});
      expect(result.ok, isTrue);
      expect(result.body, '{"id":"1"}');
    },
  );

  test(
    'asks for sign in without calling the function when there is no token',
    () async {
      var called = false;
      final client = clientFor(
        MockClient((r) async {
          called = true;
          return http.Response('', 200);
        }),
        idToken: () async => null,
      );

      final result = await client.save(request);

      expect(called, isFalse);
      expect(result.statusCode, 401);
      expect(result.body, contains('Sign in'));
    },
  );

  test('reports a token failure as 401', () async {
    final client = clientFor(
      MockClient((r) async => http.Response('', 200)),
      idToken: () async => throw Exception('offline'),
    );

    final result = await client.save(request);

    expect(result.statusCode, 401);
    expect(result.body, contains('offline'));
  });

  test('shows the error text of a quota answer', () async {
    final client = clientFor(
      MockClient(
        (r) async => http.Response('{"error":"Daily limit reached"}', 429),
      ),
    );

    final result = await client.save(request);

    expect(result.statusCode, 429);
    expect(result.body, 'Daily limit reached');
  });

  test('falls back to the raw body when a 503 is not JSON', () async {
    final client = clientFor(
      MockClient((r) async => http.Response('Service down', 503)),
    );

    final result = await client.save(request);

    expect(result.body, 'Service down');
  });

  test('explains a gateway timeout', () async {
    final client = clientFor(
      MockClient((r) async => http.Response('upstream request timeout', 504)),
    );

    final result = await client.save(request);

    expect(result.statusCode, 504);
    expect(result.body, contains('timed out'));
  });

  test('passes other errors through unchanged', () async {
    final client = clientFor(
      MockClient((r) async => http.Response('{"error":"bad"}', 400)),
    );

    final result = await client.save(request);

    expect(result.statusCode, 400);
    expect(result.ok, isFalse);
    expect(result.body, '{"error":"bad"}');
  });

  test('reports a timeout as status 0', () async {
    final client = clientFor(
      MockClient((r) => Completer<http.Response>().future),
      timeout: const Duration(milliseconds: 20),
    );

    final result = await client.save(request);

    expect(result.statusCode, 0);
    expect(result.body, contains('Timed out'));
  });

  test(
    'suggests a deploy check when a deployed function cannot be reached',
    () async {
      final client = clientFor(
        MockClient((r) async => throw http.ClientException('no route')),
      );

      final result = await client.save(request);

      expect(result.statusCode, 0);
      expect(result.body, contains('deployed'));
      expect(result.body, contains('no route'));
    },
  );

  test('suggests adb reverse when the emulator cannot be reached', () async {
    final client = clientFor(
      MockClient((r) async => throw http.ClientException('refused')),
      endpoint: Uri.parse('http://127.0.0.1:5001/demo/us-central1/save'),
    );

    final result = await client.save(request);

    expect(result.body, contains('adb reverse tcp:5001 tcp:5001'));
  });

  test(
    'saveAll saves each request in order and keeps going when one fails',
    () async {
      final sentUrls = <String>[];
      final client = clientFor(
        MockClient((r) async {
          final url = jsonDecode(r.body)['url'] as String;
          sentUrls.add(url);
          return url.endsWith('/2')
              ? http.Response('{"error":"bad"}', 400)
              : http.Response('{"id":"$url"}', 200);
        }),
      );

      final results = await client.saveAll(const [
        SharedContentRequest(url: 'https://a.b/1'),
        SharedContentRequest(url: 'https://a.b/2'),
        SharedContentRequest(url: 'https://a.b/3'),
      ]);

      expect(sentUrls, ['https://a.b/1', 'https://a.b/2', 'https://a.b/3']);
      expect(results.map((r) => r.ok), [true, false, true]);
    },
  );

  test('saveAll with nothing to save makes no request', () async {
    var called = false;
    final client = clientFor(
      MockClient((r) async {
        called = true;
        return http.Response('', 200);
      }),
    );

    expect(await client.saveAll(const []), isEmpty);
    expect(called, isFalse);
  });
}
