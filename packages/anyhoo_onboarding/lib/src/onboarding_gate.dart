import 'package:flutter/material.dart';

/// Swaps [child] for an onboarding flow while [shouldShow] is true, for onboarding that happens in place
/// (inside the app's shell) rather than on a route.
///
/// The app owns the criteria and passes them as [shouldShow]; it passes false until its data is ready. The gate
/// owns the rest: [paused], remembering a skip per [scope], and the swap itself. Whether the user is signed in is
/// not its business: the router's guard runs before any page is built.
///
/// ```dart
/// OnboardingGate(
///   shouldShow: needsPlayer,
///   scope: club.id,
///   onSkip: isAdmin ? () {} : null,
///   flowBuilder: (context, onSkip) => OnboardingFlow(steps: steps, onSkip: onSkip, onFinish: createProfile),
///   child: child,
/// )
/// ```
class OnboardingGate extends StatefulWidget {
  const OnboardingGate({
    super.key,
    required this.shouldShow,
    required this.flowBuilder,
    required this.child,
    this.scope,
    this.paused = false,
    this.onSkip,
  });

  /// Whether the user needs onboarding right now.
  final bool shouldShow;

  /// A skip is remembered per scope (for example a club id), so a new scope asks again. Also restarts the flow.
  final String? scope;

  /// Keeps [child] on screen while something else finishes, such as joining a club. The gate acts once it is no
  /// longer paused.
  final bool paused;

  /// Null means the user cannot skip. Non-null lets the user skip: this is called, and the gate stays hidden for
  /// the current [scope].
  final VoidCallback? onSkip;

  /// Builds the flow. [onSkip] is null when the user cannot skip; pass it to `OnboardingFlow.onSkip`.
  final Widget Function(BuildContext context, VoidCallback? onSkip) flowBuilder;

  final Widget child;

  @override
  State<OnboardingGate> createState() => _OnboardingGateState();
}

class _OnboardingGateState extends State<OnboardingGate> {
  final _skipped = <String?>{};

  void _skip() {
    widget.onSkip?.call();
    setState(() => _skipped.add(widget.scope));
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.shouldShow || widget.paused || _skipped.contains(widget.scope)) return widget.child;
    return KeyedSubtree(
      key: ValueKey(widget.scope),
      child: widget.flowBuilder(context, widget.onSkip == null ? null : _skip),
    );
  }
}
