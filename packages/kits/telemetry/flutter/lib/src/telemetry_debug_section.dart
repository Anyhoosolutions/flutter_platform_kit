import 'package:anyhoo_telemetry/src/telemetry_tester.dart';
import 'package:flutter/material.dart';

/// Strings for [TelemetryDebugSection]. All required, so a new one fails to compile in apps until mapped.
class TelemetryDebugStrings {
  const TelemetryDebugStrings({
    required this.title,
    required this.sendEvent,
    required this.sendError,
    required this.forceCrash,
    required this.sent,
    required this.notCollecting,
    required this.crashConfirmTitle,
    required this.crashConfirmBody,
    required this.crashConfirm,
    required this.cancel,
  });

  final String title;
  final String sendEvent;
  final String sendError;
  final String forceCrash;

  /// Shown after a test event or error was sent.
  final String sent;

  /// Shown when the build does not collect, so nothing is actually sent.
  final String notCollecting;

  final String crashConfirmTitle;
  final String crashConfirmBody;
  final String crashConfirm;
  final String cancel;
}

/// Buttons to check that Analytics, Sentry and Crashlytics receive data from this build. Put it in the debug
/// page's `extraSections`. The forced crash asks first.
class TelemetryDebugSection extends StatefulWidget {
  const TelemetryDebugSection({super.key, required this.tester, required this.strings});

  final TelemetryTester tester;
  final TelemetryDebugStrings strings;

  @override
  State<TelemetryDebugSection> createState() => _TelemetryDebugSectionState();
}

class _TelemetryDebugSectionState extends State<TelemetryDebugSection> {
  bool _sent = false;

  Future<void> _run(Future<void> Function() send) async {
    await send();
    if (mounted) setState(() => _sent = true);
  }

  Future<void> _confirmCrash() async {
    final strings = widget.strings;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(strings.crashConfirmTitle),
        content: Text(strings.crashConfirmBody),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(strings.cancel)),
          TextButton(
            key: const Key('telemetry-crash-confirm'),
            onPressed: () => Navigator.pop(context, true),
            child: Text(strings.crashConfirm),
          ),
        ],
      ),
    );
    if (confirmed == true) widget.tester.forceCrash();
  }

  @override
  Widget build(BuildContext context) {
    final strings = widget.strings;
    final tester = widget.tester;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(strings.title, style: Theme.of(context).textTheme.titleSmall),
        if (!tester.collecting)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(
              strings.notCollecting,
              key: const Key('telemetry-not-collecting'),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            OutlinedButton(
              key: const Key('telemetry-send-event'),
              onPressed: () => _run(tester.sendTestEvent),
              child: Text(strings.sendEvent),
            ),
            OutlinedButton(
              key: const Key('telemetry-send-error'),
              onPressed: () => _run(tester.sendTestError),
              child: Text(strings.sendError),
            ),
            if (tester.crashlyticsSupported)
              OutlinedButton(
                key: const Key('telemetry-force-crash'),
                onPressed: _confirmCrash,
                child: Text(strings.forceCrash),
              ),
          ],
        ),
        if (_sent)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(strings.sent, key: const Key('telemetry-sent')),
          ),
      ],
    );
  }
}
