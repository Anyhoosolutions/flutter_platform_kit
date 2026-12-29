import 'package:anyhoo_design_system/anyhoo_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'about_strings.dart';
import 'build_info.dart';

/// Build details for a bug report: commit, branch, what the backend runs, and a copy button. App-specific tools
/// (telemetry test buttons, remote-config values) go in [extraSections].
///
/// Reach it from [AboutPage]; do not link to it from anywhere users will see.
class DebugPage extends StatefulWidget {
  const DebugPage({
    super.key,
    required this.strings,
    required this.build,
    this.loadBackend,
    this.extraSections = const [],
    this.showHeader = true,
  });

  final DebugStrings strings;
  final BuildInfo build;

  /// Asks which release the backend is. Null means this build has no backend address; a throw means unreachable.
  final Future<BuildInfo> Function()? loadBackend;

  final List<Widget> extraSections;

  /// Draw the page's own headline. Turn off when the app's top bar already shows the title.
  final bool showHeader;

  @override
  State<DebugPage> createState() => _DebugPageState();
}

enum _BackendStatus { loading, notConfigured, unavailable, loaded }

class _DebugPageState extends State<DebugPage> {
  _BackendStatus _status = _BackendStatus.loading;
  BuildInfo? _backend;

  @override
  void initState() {
    super.initState();
    _loadBackend();
  }

  Future<void> _loadBackend() async {
    final load = widget.loadBackend;
    if (load == null) {
      _status = _BackendStatus.notConfigured;
      return;
    }
    try {
      final backend = await load();
      if (!mounted) return;
      setState(() {
        _backend = backend;
        _status = _BackendStatus.loaded;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _status = _BackendStatus.unavailable);
    }
  }

  Future<void> _copy(String text) async {
    final messenger = ScaffoldMessenger.of(context);
    final copied = widget.strings.copied;
    await Clipboard.setData(ClipboardData(text: text));
    messenger.showSnackBar(SnackBar(content: Text(copied), duration: const Duration(seconds: 2)));
  }

  @override
  Widget build(BuildContext context) {
    final strings = widget.strings;
    final app = widget.build;

    return ListView(
      padding: const EdgeInsets.all(DesignTokens.spacingMd),
      children: [
        if (widget.showHeader) ...[strings.title.headline(), const SizedBox(height: DesignTokens.spacingMd)],
        _Row(label: strings.commitHashLabel, value: app.commitHashShort, onTap: () => _copy(app.commitHash)),
        _Row(label: strings.branchLabel, value: app.branch),
        const SizedBox(height: DesignTokens.spacingMd),
        Text(strings.backendTitle, style: Theme.of(context).textTheme.titleSmall),
        const SizedBox(height: DesignTokens.spacingSm),
        ..._backendRows(context),
        const SizedBox(height: DesignTokens.spacingMd),
        OutlinedButton.icon(
          key: const Key('debug-copy'),
          icon: const Icon(Icons.copy),
          label: Text(strings.copyDebugInfo),
          onPressed: () => _copy(debugInfoText(app, backend: _backend)),
        ),
        for (final section in widget.extraSections) ...[const SizedBox(height: DesignTokens.spacingMd), section],
      ],
    );
  }

  List<Widget> _backendRows(BuildContext context) {
    final strings = widget.strings;
    final backend = _backend;
    switch (_status) {
      case _BackendStatus.loading:
        return [
          Row(
            children: [
              const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
              const SizedBox(width: DesignTokens.spacingSm),
              Text(strings.backendLoading),
            ],
          ),
        ];
      case _BackendStatus.notConfigured:
        return [_Note(strings.backendNotConfigured)];
      case _BackendStatus.unavailable:
        return [_Note(strings.backendUnavailable)];
      case _BackendStatus.loaded:
        return [
          _Row(label: strings.versionLabel, value: backend!.version),
          _Row(label: strings.commitHashLabel, value: backend.commitHashShort, onTap: () => _copy(backend.commitHash)),
          _Note(sameCommit(widget.build, backend) ? strings.backendSameCommit : strings.backendOtherCommit),
        ];
    }
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.label, required this.value, this.onTap});

  final String label;
  final String value;

  /// Tapping copies the full value; set only where that adds something.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListTile(
      dense: true,
      contentPadding: EdgeInsets.zero,
      title: Text(label, style: theme.textTheme.bodySmall),
      subtitle: Text(value, style: theme.textTheme.bodyMedium),
      trailing: onTap == null ? null : const Icon(Icons.copy, size: 16),
      onTap: onTap,
    );
  }
}

class _Note extends StatelessWidget {
  const _Note(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: DesignTokens.spacingSm),
    child: Text(text, style: Theme.of(context).textTheme.bodySmall),
  );
}
