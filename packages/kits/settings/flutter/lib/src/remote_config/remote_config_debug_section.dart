import 'package:anyhoo_design_system/anyhoo_design_system.dart';
import 'package:anyhoo_remote_config/anyhoo_remote_config.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Strings for [RemoteConfigDebugSection]. All required.
class RemoteConfigDebugStrings {
  const RemoteConfigDebugStrings({
    required this.title,
    required this.empty,
    required this.changed,
    required this.updated,
    required this.copied,
  });

  final String title;

  /// Shown when no values have arrived yet.
  final String empty;

  /// The badge on a value that differs from the in-app default.
  final String changed;

  /// The footer, given the time of the last update as `HH:mm:ss`. Say that rows can be tapped to copy.
  final String Function(String time) updated;

  /// Snackbar after a value is copied.
  final String copied;
}

/// Every Remote Config key the app has right now, with its value. For the debug page.
///
/// Rows are sorted by key and tap-to-copy. A badge marks values that differ from [defaults], so you can see at a
/// glance what Firebase overrides. The service cannot say whether a value came from Firebase, so a remote value
/// equal to its default is not flagged, and a key with no default is never flagged.
///
/// Needs a `RemoteConfigCubit<T>` above it. Put app-specific help (how to change a value) in [footer].
class RemoteConfigDebugSection<T extends AnyhooRemoteConfigValues<T>> extends StatelessWidget {
  const RemoteConfigDebugSection({super.key, required this.strings, this.defaults = const {}, this.footer});

  final RemoteConfigDebugStrings strings;

  /// The app's in-app defaults, usually `AppRemoteConfig.defaults`.
  final Map<String, Object> defaults;

  /// Shown under the card. Not inside it, because a `ListTile` (such as an `ExpansionTile`) paints under the card.
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<RemoteConfigCubit<T>, RemoteConfigState<T>>(
      builder: (context, state) {
        final entries = state.values.toMap().entries.toList()..sort((a, b) => a.key.compareTo(b.key));
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AnyhooStandardCard(
              title: strings.title,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (entries.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: DesignTokens.spacingSm),
                      child: Text(strings.empty),
                    )
                  else
                    for (final entry in entries)
                      _ValueRow(
                        name: entry.key,
                        value: entry.value.toString(),
                        changed: _differsFromDefault(entry.key, entry.value),
                        strings: strings,
                      ),
                  const SizedBox(height: DesignTokens.spacingSm),
                  Text(strings.updated(_time(state.latestUpdate)), style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),
            ?footer,
          ],
        );
      },
    );
  }

  bool _differsFromDefault(String key, Object? value) {
    final fallback = defaults[key];
    return fallback != null && fallback.toString() != value.toString();
  }

  static String _time(DateTime when) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(when.hour)}:${two(when.minute)}:${two(when.second)}';
  }
}

class _ValueRow extends StatelessWidget {
  const _ValueRow({required this.name, required this.value, required this.changed, required this.strings});

  final String name;
  final String value;
  final bool changed;
  final RemoteConfigDebugStrings strings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      key: Key('remote-config-$name'),
      onTap: () async {
        final messenger = ScaffoldMessenger.of(context);
        await Clipboard.setData(ClipboardData(text: value));
        messenger.showSnackBar(SnackBar(content: Text(strings.copied), duration: const Duration(seconds: 2)));
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: DesignTokens.spacingSm),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name, style: theme.textTheme.bodySmall?.copyWith(fontFamily: 'monospace')),
                  const SizedBox(height: 2),
                  Text(value, style: theme.textTheme.bodyMedium),
                ],
              ),
            ),
            if (changed)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: theme.colorScheme.tertiaryContainer,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  strings.changed,
                  style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.onTertiaryContainer),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
