import 'dart:convert';
import 'dart:io';

import '../context.dart';

const authFileName = 'auth-users.json';
const firestoreFileName = 'firestore.json';

const _ownerHeaders = {'Authorization': 'Bearer owner'};
const _batchSize = 500;

/// Reads and writes the Auth users and Firestore documents of the running
/// emulators, as JSON in Firestore's REST form.
class EmulatorData {
  EmulatorData({
    required this.projectId,
    required this.authPort,
    required this.firestorePort,
    required this.log,
    this.host = '127.0.0.1',
  });

  final String projectId;
  final String host;
  final int authPort;
  final int firestorePort;
  final void Function(String line) log;

  final _client = HttpClient()..connectionTimeout = const Duration(seconds: 10);

  void close() => _client.close(force: true);

  String get _database => 'projects/$projectId/databases/(default)/documents';

  Uri _auth(String method) =>
      Uri.parse('http://$host:$authPort/identitytoolkit.googleapis.com/v1/projects/$projectId/accounts:$method');

  Uri _documents(List<String> segments, {String suffix = '', Map<String, String>? query}) {
    final path = [for (final segment in segments) '/${Uri.encodeComponent(segment)}'].join();
    final uri = Uri.parse('http://$host:$firestorePort/v1/$_database$path$suffix');
    return query == null ? uri : uri.replace(queryParameters: query);
  }

  Future<void> exportTo(Directory directory) async {
    final auth = await _send('GET', _auth('batchGet').replace(query: 'maxResults=-1'));
    final documents = <Map<String, Object?>>[];
    await _walk(const [], documents);

    // Written only after both reads worked, so a failure leaves no half export.
    await directory.create(recursive: true);
    await _write(File('${directory.path}/$authFileName'), auth);
    await _write(File('${directory.path}/$firestoreFileName'), {'projectId': projectId, 'documents': documents});
    log(
      'Exported ${(auth['users'] as List<Object?>?)?.length ?? 0} users and ${documents.length} documents '
      'to ${directory.path}',
    );
  }

  /// Uploads the accounts in [file]. Accounts with the same id are overwritten.
  Future<void> importUsers(File file) async {
    final users = _list(_read(file), 'users', file);
    if (users.isNotEmpty) {
      final response = await _send('POST', _auth('batchCreate'), {'users': users, 'allowOverwrite': true});
      if (response['error'] case final List<Object?> errors when errors.isNotEmpty) {
        throw CliException('Some users were not imported: ${jsonEncode(errors)}');
      }
    }
    log('Imported ${users.length} users');
  }

  /// Writes each document in [file] to the path in its `name`, under this
  /// project. Documents that are not in the file stay.
  Future<void> importDocuments(File file) async {
    final writes = <({int depth, String name, Object? fields})>[];
    for (final document in _list(_read(file), 'documents', file)) {
      final name = document is Map ? document['name'] : null;
      final fields = document is Map ? document['fields'] : null;
      final marker = name is String ? name.indexOf('/documents/') : -1;
      if (marker < 0 || fields is! Map) {
        throw CliException('${file.path}: every document needs a `name` containing /documents/ and `fields`.');
      }
      final relative = (name as String).substring(marker + '/documents/'.length);
      writes.add((depth: relative.split('/').length, name: '$_database/$relative', fields: fields));
    }
    // Parents before children.
    writes.sort((a, b) => a.depth != b.depth ? a.depth.compareTo(b.depth) : a.name.compareTo(b.name));

    for (var start = 0; start < writes.length; start += _batchSize) {
      await _send('POST', _documents(const [], suffix: ':commit'), {
        'writes': [
          for (final write in writes.skip(start).take(_batchSize))
            {
              'update': {'name': write.name, 'fields': write.fields},
            },
        ],
      });
    }
    log('Imported ${writes.length} documents');
  }

  /// Adds every document below the document at [parent] to [into].
  Future<void> _walk(List<String> parent, List<Map<String, Object?>> into) async {
    final collections = <String>[];
    String? token;
    do {
      final page = await _send('POST', _documents(parent, suffix: ':listCollectionIds'), {'pageToken': ?token});
      collections.addAll((page['collectionIds'] as List<Object?>? ?? const []).whereType<String>());
      token = page['nextPageToken'] as String?;
    } while (token != null && token.isNotEmpty);

    for (final collection in collections..sort()) {
      final segments = [...parent, collection];
      final found = <Map<String, Object?>>[];
      String? page;
      do {
        final response = await _send(
          'GET',
          // showMissing: a parent that was never written still has to be
          // visited, or its subcollections are lost.
          _documents(segments, query: {'pageSize': '300', 'showMissing': 'true', 'pageToken': ?page}),
        );
        found.addAll((response['documents'] as List<Object?>? ?? const []).cast<Map<String, Object?>>());
        page = response['nextPageToken'] as String?;
      } while (page != null && page.isNotEmpty);

      found.sort((a, b) => (a['name']! as String).compareTo(b['name']! as String));
      for (final document in found) {
        final name = document['name']! as String;
        final written = document.containsKey('fields') || document.containsKey('createTime');
        if (written) into.add({'name': name, 'fields': document['fields'] ?? <String, Object?>{}});
        await _walk(name.substring(name.indexOf('/documents/') + '/documents/'.length).split('/'), into);
      }
    }
  }

  Future<Map<String, Object?>> _send(String method, Uri uri, [Object? body]) async {
    try {
      final request = await _client.openUrl(method, uri);
      _ownerHeaders.forEach(request.headers.set);
      if (body != null) {
        request.headers.contentType = ContentType.json;
        request.add(utf8.encode(jsonEncode(body)));
      }
      final response = await request.close();
      final text = await response.transform(utf8.decoder).join();
      if (response.statusCode != 200) throw CliException('${response.statusCode} from $uri: $text');
      return text.isEmpty ? {} : jsonDecode(text) as Map<String, Object?>;
    } on SocketException catch (e) {
      throw CliException('Could not reach the emulators (${e.message}). Start them with `anyhoo emulator start`.');
    }
  }

  Map<String, Object?> _read(File file) {
    if (!file.existsSync()) throw CliException('Missing ${file.path}. Run `anyhoo data export` first.');
    try {
      return jsonDecode(file.readAsStringSync()) as Map<String, Object?>;
    } on FormatException catch (e) {
      throw CliException('${file.path}: ${e.message}');
    }
  }

  List<Object?> _list(Map<String, Object?> json, String key, File file) {
    final value = json[key] ?? const <Object?>[];
    if (value is! List<Object?>) throw CliException('${file.path}: "$key" must be a list.');
    return value;
  }

  Future<void> _write(File file, Object value) =>
      file.writeAsString('${const JsonEncoder.withIndent('  ').convert(value)}\n');
}
