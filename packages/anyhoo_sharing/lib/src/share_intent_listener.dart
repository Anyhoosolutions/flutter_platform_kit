import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:receive_sharing_intent/receive_sharing_intent.dart';

/// Where shares come from. The default reads the system share sheet; tests pass their own.
abstract class ShareIntentSource {
  /// Shares that arrive while the app is running.
  Stream<List<SharedMediaFile>> get stream;

  /// The share the app was opened with, if any.
  Future<List<SharedMediaFile>> initial();

  /// Tells the platform the initial share has been handled.
  void reset();
}

class _PluginShareIntentSource implements ShareIntentSource {
  @override
  Stream<List<SharedMediaFile>> get stream =>
      ReceiveSharingIntent.instance.getMediaStream();

  @override
  Future<List<SharedMediaFile>> initial() =>
      ReceiveSharingIntent.instance.getInitialMedia();

  @override
  void reset() => ReceiveSharingIntent.instance.reset();
}

/// Calls [onShared] when something is shared to the app from the system share sheet, whether the app was closed or
/// running. It does not touch the router: the app decides what to show.
///
/// Sharing only exists on Android and iOS, so on the web and desktop this does nothing.
class ShareIntentListener extends StatefulWidget {
  const ShareIntentListener({
    super.key,
    required this.onShared,
    required this.child,
    this.source,
    @visibleForTesting this.enabled,
  });

  /// Called with the shared items. The same share arriving twice within two seconds is only reported once.
  final void Function(List<SharedMediaFile> files) onShared;

  final Widget child;

  /// Replaces the system share sheet. For tests.
  final ShareIntentSource? source;

  /// Forces the Android/iOS check on or off. For tests.
  final bool? enabled;

  @override
  State<ShareIntentListener> createState() => _ShareIntentListenerState();
}

class _ShareIntentListenerState extends State<ShareIntentListener> {
  StreamSubscription<List<SharedMediaFile>>? _subscription;
  String? _lastShare;
  Timer? _dedupe;

  static bool get _supportsShareSheet =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  @override
  void initState() {
    super.initState();
    if (!(widget.enabled ?? _supportsShareSheet)) return;
    final source = widget.source ?? _PluginShareIntentSource();

    // Shares that arrive while the app is running.
    _subscription = source.stream.listen(
      _handle,
      onError: (Object error) =>
          debugPrint('Share intent stream error: $error'),
    );

    // The share the app was opened with.
    source.initial().then((files) {
      _handle(files);
      source.reset();
    });
  }

  @override
  void dispose() {
    _dedupe?.cancel();
    _subscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;

  void _handle(List<SharedMediaFile> files) {
    if (!mounted || files.isEmpty) return;
    final key = files.map((file) => file.path).join('\n');
    if (key == _lastShare) return;
    _lastShare = key;
    _dedupe?.cancel();
    _dedupe = Timer(const Duration(seconds: 2), () => _lastShare = null);

    widget.onShared(files);
  }
}
