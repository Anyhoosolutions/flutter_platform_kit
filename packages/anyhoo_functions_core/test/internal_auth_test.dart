import 'package:anyhoo_functions_core/anyhoo_functions_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shelf/shelf.dart';

Request request(String method, {String? authorization}) => Request(
  method,
  Uri.parse('http://localhost/purge'),
  headers: {'authorization': ?authorization},
);

void main() {
  test('a non-POST request is 405', () {
    expect(rejectUnlessInternal(request('GET', authorization: 'Bearer s'), 's')?.statusCode, 405);
  });

  test('an empty secret rejects everyone, even an empty bearer', () {
    expect(rejectUnlessInternal(request('POST', authorization: 'Bearer '), '')?.statusCode, 401);
    expect(rejectUnlessInternal(request('POST', authorization: 'Bearer'), '')?.statusCode, 401);
  });

  test('a missing or wrong secret is 401 with a JSON body', () async {
    final missing = rejectUnlessInternal(request('POST'), 's')!;
    expect(missing.statusCode, 401);
    expect(missing.headers['content-type'], 'application/json');
    expect(await missing.readAsString(), '{"error":"unauthorized"}');
    expect(rejectUnlessInternal(request('POST', authorization: 'Bearer x'), 's')?.statusCode, 401);
  });

  test('the right secret lets the request through', () {
    expect(rejectUnlessInternal(request('POST', authorization: 'Bearer s'), 's'), isNull);
  });
}
