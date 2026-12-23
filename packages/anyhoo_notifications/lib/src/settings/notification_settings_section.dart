import 'package:anyhoo_design_system/anyhoo_design_system.dart';
import 'package:anyhoo_notifications/src/settings/notification_settings_cubit.dart';
import 'package:anyhoo_notifications/src/settings/notification_settings_state.dart';
import 'package:anyhoo_notifications/src/settings/notification_settings_strings.dart';
import 'package:anyhoo_notifications_models/anyhoo_notifications_models.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// A settings card with a master toggle, one toggle per [NotificationCategory] and, when
/// permission was refused, a button to the system settings. Reads and writes the
/// [NotificationSettingsCubit] above it. Meant to sit inside the app's settings page.
class NotificationSettingsSection extends StatelessWidget {
  const NotificationSettingsSection({
    super.key,
    required this.strings,
    required this.categoryLabel,
  });

  final NotificationSettingsStrings strings;

  /// The text for a category, localised by the app.
  final String Function(NotificationCategory category) categoryLabel;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<NotificationSettingsCubit, NotificationSettingsState>(
      builder: (context, state) {
        final cubit = context.read<NotificationSettingsCubit>();
        return AnyhooStandardCard(
          title: strings.title,
          child: state.isLoading
              ? const Center(child: CircularProgressIndicator())
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _SwitchRow(
                      key: const Key('notificationsMasterSwitch'),
                      label: strings.masterLabel,
                      value: state.masterEnabled,
                      onChanged: cubit.setMasterEnabled,
                    ),
                    if (state.needsSystemSettings) ...[
                      Text(strings.deniedMessage),
                      AnyhooTextButton(
                        key: const Key('notificationsOpenSettings'),
                        label: strings.openSystemSettings,
                        onPressed: cubit.openSystemSettings,
                      ),
                    ],
                    if (state.masterEnabled && cubit.categories.isNotEmpty) ...[
                      const SizedBox(height: DesignTokens.spacingMd),
                      Text(strings.categoriesHeading),
                      for (final category in cubit.categories)
                        _SwitchRow(
                          key: Key('notificationsCategory_${category.id}'),
                          label: categoryLabel(category),
                          value: state.preferences.isEnabled(category),
                          onChanged: (value) =>
                              cubit.setCategoryEnabled(category.id, value),
                        ),
                    ],
                    if (state.hasError) Text(strings.errorMessage),
                  ],
                ),
        );
      },
    );
  }
}

class _SwitchRow extends StatelessWidget {
  const _SwitchRow({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) =>
      AnyhooSwitch(label: label, value: value, onChanged: onChanged);
}
