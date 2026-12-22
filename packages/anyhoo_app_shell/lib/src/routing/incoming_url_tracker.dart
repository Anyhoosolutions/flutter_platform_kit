/// Remembers the URL an app was opened with until the auth guard has used it.
///
/// A router reports its own default location right after the first decode, before the guards have run. Without
/// this, an invite or deep link opened while signed out is lost on login. Mix it into the app's URL codec and call
/// [trackIncoming] from `decode`; the guard calls [takeIncoming] once.
///
/// ```dart
/// class AppCodec extends KaiselConfigCodec<AppRoute> with IncomingUrlTracker {
///   @override
///   KaiselConfig<AppRoute>? decode(Uri uri) {
///     trackIncoming(uri);
///     return _decode(uri);
///   }
/// }
/// ```
mixin IncomingUrlTracker {
  String? _incomingUrl;
  bool _incomingFresh = false;

  /// The last URL seen by [trackIncoming], as an in-app path (`/groups/abc?x=1`), or null before any.
  String? get incomingUrl => _incomingUrl;

  /// True when [incomingUrl] has not been consumed by [takeIncoming] yet.
  bool get incomingFresh => _incomingFresh;

  /// Records [uri] unless an earlier URL is still waiting to be taken.
  void trackIncoming(Uri uri) {
    if (_incomingFresh) return;
    _incomingUrl = inAppLocation(uri);
    _incomingFresh = true;
  }

  /// Returns the pending URL and marks it used, or null when there is none.
  String? takeIncoming() {
    if (!_incomingFresh) return null;
    _incomingFresh = false;
    return _incomingUrl;
  }

  /// [uri] as `path` or `path?query`, with an empty path as `/`.
  static String inAppLocation(Uri uri) {
    final path = uri.path.isEmpty ? '/' : uri.path;
    return uri.hasQuery ? '$path?${uri.query}' : path;
  }
}
