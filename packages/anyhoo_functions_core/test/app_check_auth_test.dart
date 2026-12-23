import 'package:anyhoo_functions_core/anyhoo_functions_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shelf/shelf.dart';

Request request(String method, {String? token}) =>
    Request(method, Uri.parse('http://localhost/fn'), headers: {'X-Firebase-AppCheck': ?token});

void main() {
  final verified = <String>[];

  setUp(verified.clear);

  Future<void> accept(String token) async => verified.add(token);
  Future<void> reject(String token) async => throw Exception('expired');

  test('a non-POST request is 405 and the token is not checked', () async {
    expect((await rejectUnlessAppCheck(request('GET', token: 't'), accept))?.statusCode, 405);
    expect(verified, isEmpty);
  });

  test('a missing or empty header is 401 with a JSON body', () async {
    final missing = (await rejectUnlessAppCheck(request('POST'), accept))!;
    expect(missing.statusCode, 401);
    expect(missing.headers['content-type'], 'application/json');
    expect(await missing.readAsString(), '{"error":"app-check-token-missing"}');
    expect((await rejectUnlessAppCheck(request('POST', token: ''), accept))?.statusCode, 401);
    expect(verified, isEmpty);
  });

  test('a token the verifier throws on is 403', () async {
    final response = (await rejectUnlessAppCheck(request('POST', token: 'bad'), reject))!;

    expect(response.statusCode, 403);
    expect(await response.readAsString(), '{"error":"app-check-token-invalid"}');
  });

  test('a verifier that fails for any reason fails closed', () async {
    final response = await rejectUnlessAppCheck(request('POST', token: 't'), (_) => throw StateError('jwks down'));

    expect(response?.statusCode, 403);
  });

  test('a valid token lets the request through, and the verifier got the token', () async {
    expect(await rejectUnlessAppCheck(request('POST', token: 'good'), accept), isNull);
    expect(verified, ['good']);
  });
}
