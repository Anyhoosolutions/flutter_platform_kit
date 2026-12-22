import 'dart:async';

import 'package:flutter/foundation.dart';

/// Notifies its listeners whenever [stream] emits.
///
/// Router-agnostic: pass it to kaisel's `reevaluateOn` or go_router's `refreshListenable` so the route guards run
/// again when the signed-in user changes.
///
/// ```dart
/// final refresh = StreamRefreshListenable(authCubit.stream);
/// ```
class StreamRefreshListenable extends ChangeNotifier {
  StreamRefreshListenable(Stream<Object?> stream) {
    _subscription = stream.listen((_) => notifyListeners());
  }

  late final StreamSubscription<Object?> _subscription;

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}
