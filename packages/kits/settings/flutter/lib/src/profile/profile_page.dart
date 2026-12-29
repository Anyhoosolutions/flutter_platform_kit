import 'package:anyhoo_auth/anyhoo_auth.dart';
import 'package:anyhoo_design_system/anyhoo_design_system.dart';
import 'package:anyhoo_models/anyhoo_models.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'profile_avatar.dart';
import 'profile_cubit.dart';
import 'profile_dialogs.dart';
import 'profile_state.dart';
import 'profile_strings.dart';

/// The signed-in user's profile: name, avatar, email, sign-in methods, password, logout and account deletion.
///
/// Needs a [ProfileCubit] (already loaded) and an `AnyhooAuthCubit<T>` above it in the tree.
class ProfilePage<T extends AnyhooUser> extends StatelessWidget {
  const ProfilePage({super.key, required this.strings, this.extraSections = const [], this.showHeader = true});

  final ProfileStrings strings;

  /// App-specific widgets shown right under the profile card.
  final List<Widget> extraSections;

  /// Draw the page's own headline. Turn off when the app's top bar already shows the title.
  final bool showHeader;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ProfileCubit<T>, ProfileState>(
      builder: (context, state) {
        if (state.isLoading) {
          return const Center(child: CircularProgressIndicator());
        }

        return ListView(
          padding: const EdgeInsets.all(DesignTokens.spacingMd),
          children: [
            if (showHeader) ...[strings.header.headline(), const SizedBox(height: DesignTokens.spacingMd)],
            AnyhooProfileCard(
              name: state.displayName.isEmpty ? strings.nameNotSet : state.displayName,
              handle: _handle(state),
              avatar: ProfileAvatar(displayName: state.displayName, email: state.email, photoUrl: state.photoUrl),
              actionLabel: strings.editName,
              onAction: state.isSaving ? null : () => _editName(context, state.displayName),
            ),
            for (final section in extraSections) ...[const SizedBox(height: DesignTokens.spacingSm), section],
            if (state.isPrivateRelay) ...[const SizedBox(height: DesignTokens.spacingSm), Text(strings.privateRelay)],
            if (state.hasEmail && !state.emailVerified) ...[
              const SizedBox(height: DesignTokens.spacingSm),
              Text(strings.notVerified),
              AnyhooTextButton(
                label: strings.sendVerification,
                onPressed: state.isSaving ? null : () => context.read<ProfileCubit<T>>().sendEmailVerification(),
              ),
            ],
            const SizedBox(height: DesignTokens.spacingMd),
            AnyhooStandardCard(title: strings.signInMethods, child: Text(_methods(state))),
            if (state.hasPasswordProvider)
              AnyhooListItem(
                title: strings.changePassword,
                leadingIcon: Icons.password,
                showChevron: false,
                onTap: state.isSaving ? null : () => _changePassword(context),
              ),
            AnyhooListItem(
              key: const Key('profile-sign-out'),
              title: strings.logout,
              leadingIcon: Icons.logout,
              showChevron: false,
              onTap: state.isSaving ? null : () => context.read<AnyhooAuthCubit<T>>().logout(),
            ),
            AnyhooListItem(
              key: const Key('profile-delete'),
              title: strings.deleteAccount,
              leadingIcon: Icons.delete_outline,
              showChevron: false,
              onTap: state.isSaving ? null : () => _deleteAccount(context, state),
            ),
            if (state.notice != null) ...[
              const SizedBox(height: DesignTokens.spacingSm),
              Text(key: const Key('profile-notice'), _notice(state.notice!)),
            ],
            if (state.error != null) ...[
              const SizedBox(height: DesignTokens.spacingSm),
              Text(key: const Key('profile-error'), _error(state.error!)),
            ],
          ],
        );
      },
    );
  }

  String _handle(ProfileState state) {
    if (state.isAnonymous && !state.hasEmail) {
      return strings.guest;
    }
    if (!state.hasEmail) {
      return strings.noEmail;
    }
    if (state.emailVerified) {
      return '${state.email} · ${strings.verified}';
    }
    return state.email;
  }

  String _methods(ProfileState state) {
    if (state.isAnonymous && state.providerIds.isEmpty) {
      return strings.guest;
    }
    final formatted = strings.formatList(state.providerIds.map(strings.providerLabel));
    return formatted.isEmpty ? strings.providerUnknown : formatted;
  }

  String _notice(ProfileNotice notice) {
    return switch (notice) {
      ProfileNotice.nameSaved => strings.nameSaved,
      ProfileNotice.verificationSent => strings.verificationSent,
      ProfileNotice.passwordChanged => strings.passwordChanged,
    };
  }

  String _error(ProfileError error) {
    return switch (error) {
      ProfileError.wrongPassword => strings.wrongPassword,
      ProfileError.weakPassword => strings.weakPassword,
      ProfileError.recentLoginRequired => strings.recentLoginRequired,
      ProfileError.noUser || ProfileError.generic => strings.genericError,
    };
  }

  Future<void> _editName(BuildContext context, String currentName) async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => ProfileNameDialog(initialName: currentName, strings: strings),
    );
    if (name == null || !context.mounted) {
      return;
    }
    await context.read<ProfileCubit<T>>().saveDisplayName(name);
  }

  Future<void> _changePassword(BuildContext context) async {
    final passwords = await showDialog<({String currentPassword, String newPassword})>(
      context: context,
      builder: (_) => ProfilePasswordDialog(strings: strings),
    );
    if (passwords == null || !context.mounted) {
      return;
    }
    await context.read<ProfileCubit<T>>().updatePassword(
      currentPassword: passwords.currentPassword,
      newPassword: passwords.newPassword,
    );
  }

  Future<void> _deleteAccount(BuildContext context, ProfileState state) async {
    final password = await showDialog<String>(
      context: context,
      builder: (_) => ProfileDeleteDialog(strings: strings, requirePassword: state.hasPasswordProvider),
    );
    if (password == null || !context.mounted) {
      return;
    }
    await context.read<ProfileCubit<T>>().deleteAccount(currentPassword: password.isEmpty ? null : password);
  }
}
