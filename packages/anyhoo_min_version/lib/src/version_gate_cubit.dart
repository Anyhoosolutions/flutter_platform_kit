import 'dart:async';

import 'package:anyhoo_remote_config/anyhoo_remote_config.dart';
import 'package:bloc/bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:logging/logging.dart';

import 'min_version_config.dart';
import 'version_gate_decision.dart';

final _log = Logger('VersionGateCubit');

class VersionGateState extends Equatable {
  const VersionGateState({
    this.status = VersionGateStatus.allowed,
    this.updateUrl,
    this.recommendedDismissed = false,
  });

  final VersionGateStatus status;

  /// A store link from Remote Config, if one is set for this platform.
  final String? updateUrl;

  /// The user closed the banner. Lasts until the app restarts.
  final bool recommendedDismissed;

  @override
  List<Object?> get props => [status, updateUrl, recommendedDismissed];
}

/// Emits whether the app may run, from Remote Config.
///
/// It does not call `setupRemoteConfig`: pass the same [service] the app's `RemoteConfigCubit` uses. It
/// re-evaluates on every Remote Config update and when [onResumed] is called.
class VersionGateCubit extends Cubit<VersionGateState> {
  VersionGateCubit({
    required this.service,
    required this.currentVersion,
    MinVersionPlatform? platform,
    this.enforceOnWeb = false,
  }) : platform = platform ?? MinVersionPlatform.current,
       super(const VersionGateState()) {
    _subscription = service.getConfigUpdatesStream().listen((_) => _evaluate());
    _evaluate();
  }

  final AnyhooRemoteConfigService service;

  /// `AppVersion().version`.
  final String currentVersion;
  final MinVersionPlatform platform;

  /// A reload fetches the new web build, so web is never blocked unless the app opts in. The banner still works.
  final bool enforceOnWeb;

  StreamSubscription<void>? _subscription;
  Future<void> _pending = Future<void>.value();
  final _loggedBad = <String>{};

  /// Completes when the evaluation that is running now has finished. For tests.
  Future<void> get settled => _pending;

  /// Call when the app comes back to the foreground: asks Remote Config to fetch (it respects the minimum fetch
  /// interval), then re-evaluates.
  Future<void> onResumed() async {
    try {
      await service.refresh();
    } catch (error, stackTrace) {
      _log.warning('Remote config refresh failed', error, stackTrace);
    }
    await _evaluate();
  }

  void dismissRecommended() {
    if (state.status != VersionGateStatus.updateRecommended) return;
    emit(
      VersionGateState(
        status: state.status,
        updateUrl: state.updateUrl,
        recommendedDismissed: true,
      ),
    );
  }

  Future<void> _evaluate() {
    _pending = _pending.then((_) => _read());
    return _pending;
  }

  Future<void> _read() async {
    if (isClosed) return;
    try {
      final values = await service.getAll();
      if (isClosed) return;
      final config = MinVersionConfig.fromValues(values, platform: platform);
      _warnIfUnparsable(MinVersionKeys.minVersion, config.min);
      _warnIfUnparsable(MinVersionKeys.recommendedVersion, config.recommended);

      final ignoreMin = platform == MinVersionPlatform.web && !enforceOnWeb;
      final status = decideVersionGate(
        current: currentVersion,
        min: ignoreMin ? null : config.min,
        recommended: config.recommended,
      );
      emit(
        VersionGateState(
          status: status,
          updateUrl: config.updateUrl,
          recommendedDismissed:
              status == VersionGateStatus.updateRecommended &&
              state.status == status &&
              state.recommendedDismissed,
        ),
      );
    } catch (error, stackTrace) {
      // Fail open: keep whatever we had, never block because of an error.
      _log.warning('Could not read the minimum version', error, stackTrace);
    }
  }

  void _warnIfUnparsable(String key, String? value) {
    if (value != null &&
        parseVersion(value) == null &&
        _loggedBad.add('$key=$value')) {
      _log.warning('Ignoring $key "$value": not a version like 1.4.0');
    }
  }

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    _subscription = null;
    return super.close();
  }
}
