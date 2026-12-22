import 'package:anyhoo_sharing/anyhoo_sharing.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  SharedMediaFile text(String path, {String? message}) =>
      SharedMediaFile(path: path, type: SharedMediaType.text, message: message);

  group('sharedContentFrom', () {
    test('sends a link as the url', () {
      final request = sharedContentFrom(text('https://www.instagram.com/p/abc123/'));

      expect(request?.url, 'https://www.instagram.com/p/abc123/');
      expect(request?.rawText, isNull);
    });

    test('keeps text that sits beside the link and drops trailing punctuation', () {
      final request = sharedContentFrom(text('Look at this https://www.instagram.com/reel/xyz/.'));

      expect(request?.url, 'https://www.instagram.com/reel/xyz/');
      expect(request?.rawText, 'Look at this');
    });

    test('joins the text before and after the link, and the message', () {
      final request = sharedContentFrom(text('Before https://example.com/a after', message: 'note'));

      expect(request?.url, 'https://example.com/a');
      expect(request?.rawText, 'Before\nafter\nnote');
    });

    test('sends text without a link as rawText only', () {
      final request = sharedContentFrom(text('Just some words'));

      expect(request?.url, isNull);
      expect(request?.rawText, 'Just some words');
    });

    test('returns null when there is nothing to send', () {
      expect(sharedContentFrom(text('  ')), isNull);
    });
  });

  test('toJson leaves out what is missing', () {
    expect(const SharedContentRequest(url: 'https://a.b').toJson(), {'url': 'https://a.b'});
    expect(const SharedContentRequest(rawText: 'hi').toJson(), {'rawText': 'hi'});
  });

  test('SharedSaveResult.ok is true for 2xx only', () {
    expect(const SharedSaveResult(statusCode: 200, body: '').ok, isTrue);
    expect(const SharedSaveResult(statusCode: 299, body: '').ok, isTrue);
    expect(const SharedSaveResult(statusCode: 300, body: '').ok, isFalse);
    expect(const SharedSaveResult(statusCode: 0, body: '').ok, isFalse);
  });
}
