import 'package:anyhoo_firebase/src/services/storage/anyhoo_upload_task.dart';
import 'package:firebase_storage/firebase_storage.dart';

class AnyhooFirebaseUploadTask implements AnyhooUploadTask {
  final UploadTask uploadTask;

  AnyhooFirebaseUploadTask({required this.uploadTask});

  /// Waits for the upload to finish, then returns the file's download URL.
  ///
  /// Asking before the upload has finished fails with `object-not-found`,
  /// since there is no file yet.
  @override
  Future<String> getDownloadUrl() async {
    final snapshot = await uploadTask;
    return snapshot.ref.getDownloadURL();
  }

  @override
  Future<void> cancel() {
    return uploadTask.cancel();
  }

  @override
  Stream<int> getBytesTransferred() {
    return uploadTask.snapshotEvents.map((event) => event.bytesTransferred);
  }

  @override
  bool isComplete() {
    return uploadTask.snapshot.state == TaskState.success;
  }
}
