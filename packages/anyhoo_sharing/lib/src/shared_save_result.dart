/// What the save function answered, or why the request never reached it (status code 0).
class SharedSaveResult {
  const SharedSaveResult({required this.statusCode, required this.body});

  final int statusCode;
  final String body;

  bool get ok => statusCode >= 200 && statusCode < 300;
}
