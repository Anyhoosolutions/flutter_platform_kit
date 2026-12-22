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
    return Banner(
      message: message,
      location: location,
      color: color ?? Colors.orange.shade800,
      child: child,
    );
  }
}
