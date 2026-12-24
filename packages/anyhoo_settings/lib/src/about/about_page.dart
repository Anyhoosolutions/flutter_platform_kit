import 'package:anyhoo_design_system/anyhoo_design_system.dart';
import 'package:flutter/material.dart';

import 'about_strings.dart';
import 'build_info.dart';

/// The standard About page: version and build date, a licenses button and, for people who are allowed and know
/// where to tap, a way into the debug page.
///
/// The debug entry is hidden unless one of these holds:
/// - [alwaysShowDebug] is true (pass `kDebugMode`), or
/// - [debugAvailable] is true (the app's remote flag allows it for this user) and the version has been tapped
///   [unlockTaps] times. The unlock lasts for this page only.
///
/// With neither, tapping the version [unlockTaps] times shows a snackbar saying debug tools are not available.
class AboutPage extends StatefulWidget {
  const AboutPage({
    super.key,
    required this.strings,
    required this.build,
    this.debugAvailable = false,
    this.alwaysShowDebug = false,
    this.onOpenDebug,
    this.unlockTaps = 7,
    this.extraSections = const [],
    this.showHeader = true,
    this.onOpenLicenses,
  });

  final AboutStrings strings;
  final BuildInfo build;

  /// Whether this user may unlock the debug page. Usually a remote-config flag.
  final bool debugAvailable;

  /// Show the debug entry without tapping, for debug builds.
  final bool alwaysShowDebug;

  /// Opens the debug page (the app owns navigation). No entry is shown when null.
  final VoidCallback? onOpenDebug;

  final int unlockTaps;

  /// App-specific widgets (links, contact) shown under the build date.
  final List<Widget> extraSections;

  /// Draw the page's own headline. Turn off when the app's top bar already shows the title.
  final bool showHeader;

  /// Opens the licenses (the app owns navigation). Defaults to Flutter's `showLicensePage`, which brings its own
  /// app bar; apps with a top bar of their own should pass this and show a [LicensesList].
  final VoidCallback? onOpenLicenses;

  @override
  State<AboutPage> createState() => _AboutPageState();
}

class _AboutPageState extends State<AboutPage> {
  int _taps = 0;
  bool _unlocked = false;

  void _onVersionTap() {
    if (_unlocked || widget.alwaysShowDebug) return;
    _taps++;
    if (!widget.debugAvailable) {
      // Say so once, after the same number of taps that would have unlocked it.
      if (_taps == widget.unlockTaps) {
        ScaffoldMessenger.maybeOf(
          context,
        )?.showSnackBar(SnackBar(content: Text(widget.strings.debugUnavailable), duration: const Duration(seconds: 2)));
      }
      return;
    }
    if (_taps >= widget.unlockTaps) {
      setState(() => _unlocked = true);
      ScaffoldMessenger.maybeOf(
        context,
      )?.showSnackBar(SnackBar(content: Text(widget.strings.debugUnlocked), duration: const Duration(seconds: 2)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = widget.strings;
    final showDebug = widget.onOpenDebug != null && (widget.alwaysShowDebug || _unlocked);

    return ListView(
      padding: const EdgeInsets.all(DesignTokens.spacingMd),
      children: [
        if (widget.showHeader) ...[strings.header.headline(), const SizedBox(height: DesignTokens.spacingMd)],
        GestureDetector(
          key: const Key('about-version'),
          behavior: HitTestBehavior.opaque,
          onTap: _onVersionTap,
          child: AnyhooStandardCard(title: strings.versionLabel, child: Text(widget.build.version)),
        ),
        const SizedBox(height: DesignTokens.spacingMd),
        AnyhooStandardCard(title: strings.buildDateLabel, child: Text(formatBuildDate(widget.build.buildDate))),
        for (final section in widget.extraSections) ...[const SizedBox(height: DesignTokens.spacingMd), section],
        const SizedBox(height: DesignTokens.spacingMd),
        AnyhooListItem(
          key: const Key('about-licenses'),
          title: strings.licenses,
          leadingIcon: Icons.description_outlined,
          onTap:
              widget.onOpenLicenses ??
              () => showLicensePage(context: context, applicationVersion: widget.build.version),
        ),
        if (showDebug)
          AnyhooListItem(
            key: const Key('about-debug'),
            title: strings.debugTools,
            leadingIcon: Icons.bug_report_outlined,
            onTap: widget.onOpenDebug,
          ),
      ],
    );
  }
}
