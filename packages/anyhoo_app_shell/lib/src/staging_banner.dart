import 'package:flutter/material.dart';

/// A corner ribbon that marks a staging build, so nobody mistakes it for production.
///
/// Wrap the part of the screen that should carry the ribbon, and only when
/// `AppEnvironment.isStaging` is true. Where to put it is up to the app: around the
/// whole page body keeps it clear of a top bar.
class StagingBanner extends StatelessWidget {
  const StagingBanner({
    super.key,
    required this.child,
    this.message = 'STAGING',
    this.location = BannerLocation.topStart,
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
