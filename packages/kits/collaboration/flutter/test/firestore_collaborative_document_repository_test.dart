import 'package:anyhoo_collaboration_flutter/anyhoo_collaboration_flutter.dart';
import 'package:anyhoo_firebase/anyhoo_firebase.dart';
import 'package:flutter_test/flutter_test.dart';

/// Records what the repository writes. Everything else is not used.
class _FirestoreService implements FirestoreService {
  final documents = <String, Map<String, dynamic>>{};
  final added = <({String path, String? docId, Map<String, dynamic> data})>[];
  final updated = <({String path, String id, Map<String, dynamic> data})>[];

  @override
  Future<Map<String, dynamic>?> getDocument(String path) async => documents[path];

  @override
  Future<String> addDocument({
    required String path,
    required Map<String, dynamic> data,
    String? docId,
    Map<String, String>? idFields,
  }) async {
    added.add((path: path, docId: docId, data: data));
    return docId ?? '';
  }

  @override
  Future<void> updateDocument(String path, String id, Map<String, dynamic> data) async {
    updated.add((path: path, id: id, data: data));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late _FirestoreService service;
  late FirestoreCollaborativeDocumentRepository repository;

  setUp(() {
    service = _FirestoreService()..documents['groups/g1'] = {'id': 'g1', 'ownerId': 'alice'};
    repository = FirestoreCollaborativeDocumentRepository(firestoreService: service);
  });

  test('creates default settings when the document has none', () async {
    await repository.setCollaborative('groups', 'g1', true);

    expect(service.updated, isEmpty);
    expect(service.added, hasLength(1));
    final added = service.added.single;
    expect(added.path, 'groups/g1/collaboration');
    expect(added.docId, 'info');
    expect(added.data['isCollaborative'], true);
    expect(added.data['roles'], isEmpty);
    expect(added.data['blockedUserIds'], isEmpty);
  });

  test('updates only the flag when the settings exist', () async {
    service.documents['groups/g1/collaboration/info'] = {'isCollaborative': false, 'roles': <String, String>{}};

    await repository.setCollaborative('groups', 'g1', true);

    expect(service.added, isEmpty);
    expect(service.updated.single.path, 'groups/g1/collaboration');
    expect(service.updated.single.id, 'info');
    expect(service.updated.single.data, {'isCollaborative': true});
  });

  test('fails when the document itself is not there', () async {
    service.documents.remove('groups/g1');

    expect(() => repository.setCollaborative('groups', 'g1', true), throwsException);
    expect(service.added, isEmpty);
  });
}
