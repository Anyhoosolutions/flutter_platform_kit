import 'dart:async';

import 'package:anyhoo_firebase/src/services/storage/anyhoo_firebase_upload_task.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockReference extends Mock implements Reference {}

class _MockTaskSnapshot extends Mock implements TaskSnapshot {}

/// An [UploadTask] that finishes when [finish] is called, like a real upload.
class _FakeUploadTask extends Fake implements UploadTask {
  _FakeUploadTask(this._snapshot);

  final TaskSnapshot _snapshot;
  final _done = Completer<TaskSnapshot>();

  void finish() => _done.complete(_snapshot);

  @override
  TaskSnapshot get snapshot => _snapshot;

  @override
  Future<S> then<S>(
    FutureOr<S> Function(TaskSnapshot) onValue, {
    Function? onError,
  }) => _done.future.then(onValue, onError: onError);
}

void main() {
  test('getDownloadUrl waits for the upload to finish', () async {
    final ref = _MockReference();
    final snapshot = _MockTaskSnapshot();
    when(() => snapshot.ref).thenReturn(ref);
    when(ref.getDownloadURL)
        .thenAnswer((_) async => 'https://example.com/image.jpg');
    final upload = _FakeUploadTask(snapshot);

    final url = AnyhooFirebaseUploadTask(uploadTask: upload).getDownloadUrl();
    await pumpEventQueue();
    verifyNever(ref.getDownloadURL);

    upload.finish();
    expect(await url, 'https://example.com/image.jpg');
    verify(ref.getDownloadURL).called(1);
  });
}
