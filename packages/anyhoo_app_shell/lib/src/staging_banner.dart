import 'package:flutter/material.dart';

/// A corner ribbon that marks a staging build, so nobody mistakes it for production.
///
/// `AnyhooAppShell` adds it over every page of a staging build, so apps do not need to. It sits at the bottom left by
/// default, clear of the top bar's menu and the usual bottom right add button.
class StagingBanner extends StatelessWidget {
  const StagingBanner({
    super.key,
    required this.child,
    this.message = 'STAGING',
    this.location = BannerLocation.bottomStart,
    this.color,
  });

  final Widget child;

  /// The text on the ribbon.
  final String message;

  final BannerLocation location;

  /// The ribbon colour. Defaults to a dark orange.
  final Color? color;

  @override
  Widget build(BuildContext context) {
    // The ribbon is drawn inside the safe area, so it does not end up under the status bar, a notch or the
    // home indicator. The page itself still fills the whole screen.
    return Stack(
      textDirection: Directionality.of(context),
      children: [
        child,
        Positioned.fill(
          child: IgnorePointer(
            child: Padding(
              padding: MediaQuery.paddingOf(context),
              child: Banner(
                message: message,
                location: location,
                color: color ?? Colors.orange.shade800,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
