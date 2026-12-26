import 'dart:convert';

import 'package:anyhoo_collaboration_functions/anyhoo_collaboration_functions.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shelf/shelf.dart';

Request post(String body) => Request('POST', Uri.parse('http://localhost/f'), body: body);

void main() {
  final store = InMemoryDocumentStore();

  group('acceptInviteHandler', () {
    final handler = acceptInviteHandler(store: () => store);

    test('answers 400 when the body is not JSON', () async {
      expect((await handler(post('nope'))).statusCode, 400);
    });

    test('answers 400 when the body is not an acceptance', () async {
      final response = await handler(post('{"x":1}'));
      expect(response.statusCode, 400);
      expect(jsonDecode(await response.readAsString()), contains('error'));
    });
  });

  group('syncCollaborationAccessHandler', () {
    final handler = syncCollaborationAccessHandler(store: () => store);

    test('answers 400 without a path', () async {
      final response = await handler(post('{}'));
      expect(response.statusCode, 400);
      expect(jsonDecode(await response.readAsString()), {'error': 'path is required'});
    });

    test('answers 400 when the body is not JSON or not an object', () async {
      expect((await handler(post('nope'))).statusCode, 400);
      expect((await handler(post('[1]'))).statusCode, 400);
    });

    test('does nothing when the settings were deleted (after is null)', () async {
      const path = 'recipes/r1/collaboration/info';
      final response = await handler(post(jsonEncode({'path': path})));
      expect(response.statusCode, 200);
      expect(jsonDecode(await response.readAsString()), {'message': 'synced', 'path': path});
    });
  });
}
