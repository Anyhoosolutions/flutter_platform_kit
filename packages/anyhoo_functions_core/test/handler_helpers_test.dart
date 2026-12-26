
import 'package:anyhoo_functions_core/anyhoo_functions_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shelf/shelf.dart';

Request request(String method, {String body = '{}', String? authorization}) => Request(
  method,
  Uri.parse('http://localhost/f'),
  body: body,
  headers: {'authorization': ?authorization},
);

void main() {
  group('internalOnly', () {
    final handler = internalOnly(() => 's', (_) => Response.ok('ran'));

    test('runs the handler for a POST with the secret', () async {
      final response = await handler(request('POST', authorization: 'Bearer s'));
      expect(response.statusCode, 200);
      expect(await response.readAsString(), 'ran');
    });

    test('rejects a wrong secret, a missing one and a non-POST without running the handler', () async {
      var ran = false;
      final guarded = internalOnly(() => 's', (_) {
        ran = true;
        return Response.ok('');
      });
      expect((await guarded(request('POST', authorization: 'Bearer nope'))).statusCode, 401);
      expect((await guarded(request('POST'))).statusCode, 401);
      expect((await guarded(request('GET', authorization: 'Bearer s'))).statusCode, 405);
      expect(ran, isFalse);
    });

    test('an empty secret rejects everyone', () async {
      final guarded = internalOnly(() => '', (_) => Response.ok(''));
      expect((await guarded(request('POST', authorization: 'Bearer '))).statusCode, 401);
    });

    test('reads the secret per request', () async {
      var secret = 'a';
      final guarded = internalOnly(() => secret, (_) => Response.ok(''));
      expect((await guarded(request('POST', authorization: 'Bearer a'))).statusCode, 200);
      secret = 'b';
      expect((await guarded(request('POST', authorization: 'Bearer a'))).statusCode, 401);
    });
  });

  group('readJson', () {
    test('builds the object from a JSON body', () async {
      expect(await readJson(request('POST', body: '{"a":1}'), (m) => m['a']), 1);
    });

    test('a body that is not JSON or not an object is a FormatException', () {
      expect(readJson(request('POST', body: 'nope'), (m) => m), throwsFormatException);
      expect(readJson(request('POST', body: '[1]'), (m) => m), throwsFormatException);
    });

    test('a fromJson that throws is a FormatException', () {
      expect(readJson<int>(request('POST'), (m) => m['a'] as int), throwsFormatException);
    });
  });
}
