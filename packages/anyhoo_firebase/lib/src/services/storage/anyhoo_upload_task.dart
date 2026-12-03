abstract class AnyhooUploadTask {
  Future<void> cancel();

  /// Waits for the upload to finish, then returns the file's download URL.
  Future<String> getDownloadUrl();
  bool isComplete();
  Stream<int> getBytesTransferred();
}
