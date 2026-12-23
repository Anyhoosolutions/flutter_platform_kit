import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'store_links.dart';
import 'update_required_page.dart';
import 'version_gate_cubit.dart';
import 'version_gate_decision.dart';

/// Wraps the app: shows [child] normally, a dismissible banner above it when an update is recommended, and
/// [UpdateRequiredPage] instead of it when the version is below the minimum.
///
/// It needs a [VersionGateCubit] above it. No route is involved, so it works before the router exists and cannot
/// be navigated around with a deep link.
///
/// ```dart
/// MaterialApp.router(
///   builder: (context, child) => VersionGate(
///     storeLinks: const StoreLinks(androidPackage: 'com.example.app', appleId: '1234567890'),
///     strings: strings,
///     logo: const AppLogo(),
///     child: child!,
///   ),
/// )
/// ```
///
/// While the page shows, the app underneath is removed from the tree, so its navigation state is rebuilt once the
/// minimum is lowered again.
class VersionGate extends StatefulWidget {
  const VersionGate({
    super.key,
    required this.child,
    this.strings = const UpdateRequiredStrings(),
    this.storeLinks = const StoreLinks(),
    this.logo,
    this.onOpenStore,
  });

  final Widget child;
  final UpdateRequiredStrings strings;
  final StoreLinks storeLinks;
  final Widget? logo;

  /// Replaces opening the store. Mostly for tests.
  final Future<bool> Function()? onOpenStore;

  @override
  State<VersionGate> createState() => _VersionGateState();
}

class _VersionGateState extends State<VersionGate> {
  late final AppLifecycleListener _lifecycle;
  var _storeFailed = false;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onResume: () => context.read<VersionGateCubit>().onResumed(),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _openStore() async {
    final cubit = context.read<VersionGateCubit>();
    final opened =
        await (widget.onOpenStore?.call() ??
            widget.storeLinks.open(
              cubit.platform,
              override: cubit.state.updateUrl,
            ));
    if (mounted) setState(() => _storeFailed = !opened);
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<VersionGateCubit, VersionGateState>(
      builder: (context, state) {
        switch (state.status) {
          case VersionGateStatus.allowed:
            return widget.child;
          case VersionGateStatus.updateRequired:
            // Its own Navigator, so that PopScope can swallow the Android back button.
            return Navigator(
              onGenerateRoute: (_) => MaterialPageRoute<void>(
                builder: (_) => UpdateRequiredPage(
                  strings: widget.strings,
                  logo: widget.logo,
                  showStoreError: _storeFailed,
                  onOpenStore: _openStore,
                ),
              ),
            );
          case VersionGateStatus.updateRecommended:
            if (state.recommendedDismissed) return widget.child;
            return Column(
              children: [
                _UpdateBanner(
                  strings: widget.strings,
                  onUpdate: _openStore,
                  onLater: context.read<VersionGateCubit>().dismissRecommended,
                ),
                Expanded(
                  child: MediaQuery.removePadding(
                    context: context,
                    removeTop: true,
                    child: widget.child,
                  ),
                ),
              ],
            );
        }
      },
    );
  }
}

class _UpdateBanner extends StatelessWidget {
  const _UpdateBanner({
    required this.strings,
    required this.onUpdate,
    required this.onLater,
  });

  final UpdateRequiredStrings strings;
  final VoidCallback onUpdate;
  final VoidCallback onLater;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.secondaryContainer,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  strings.bannerText,
                  style: TextStyle(color: scheme.onSecondaryContainer),
                ),
              ),
              TextButton(onPressed: onLater, child: Text(strings.later)),
              TextButton(onPressed: onUpdate, child: Text(strings.button)),
            ],
          ),
        ),
      ),
    );
  }
}
