import 'package:anyhoo_functions_core/anyhoo_functions_core.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late InMemoryDocumentStore store;

  setUp(() => store = InMemoryDocumentStore());

  test('getData is null for a missing document', () async {
    expect(await store.getData('a/b'), isNull);
  });

  test('getDocument converts data and throws when missing', () async {
    store.documents['a/b'] = {'n': 1};
    expect(await store.getDocument('a/b', (d) => d['n']), 1);
    expect(store.getDocument('a/missing', (d) => d), throwsException);
  });

  test('createDocument creates once and refuses an existing document', () async {
    await store.createDocument('a/b', {'n': 1});
    expect(await store.getData('a/b'), {'n': 1});
    expect(store.createDocument('a/b', {'n': 2}), throwsException);
    expect(await store.getData('a/b'), {'n': 1});
  });

  test('setDocument overwrites', () async {
    await store.setDocument('a/b', {'n': 1, 'm': 1});
    await store.setDocument('a/b', {'n': 2});
    expect(await store.getData('a/b'), {'n': 2});
  });

  test('updateDocument merges and throws when missing', () async {
    store.documents['a/b'] = {'n': 1, 'm': 1};
    await store.updateDocument('a/b', {'n': 2});
    expect(await store.getData('a/b'), {'n': 2, 'm': 1});
    expect(store.updateDocument('a/missing', {'n': 1}), throwsException);
  });

  test('getData returns a copy', () async {
    store.documents['a/b'] = {'n': 1};
    (await store.getData('a/b'))!['n'] = 99;
    expect(store.documents['a/b'], {'n': 1});
  });
}
