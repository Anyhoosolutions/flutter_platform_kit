import 'package:anyhoo_design_system/anyhoo_design_system.dart';
import 'package:flutter/material.dart';

import 'profile_strings.dart';

class ProfileNameDialog extends StatefulWidget {
  const ProfileNameDialog({super.key, required this.initialName, required this.strings});

  final String initialName;
  final ProfileStrings strings;

  @override
  State<ProfileNameDialog> createState() => _ProfileNameDialogState();
}

class _ProfileNameDialogState extends State<ProfileNameDialog> {
  late final TextEditingController _controller = TextEditingController(text: widget.initialName);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = widget.strings;
    return AlertDialog(
      title: Text(strings.editNameTitle),
      content: TextField(
        key: const Key('profile-name-field'),
        controller: _controller,
        decoration: InputDecoration(hintText: strings.editNameHint),
        autofocus: true,
        textCapitalization: TextCapitalization.words,
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(strings.cancel)),
        TextButton(
          key: const Key('profile-name-save'),
          onPressed: () {
            final name = _controller.text.trim();
            if (name.isEmpty) {
              return;
            }
            Navigator.pop(context, name);
          },
          child: Text(strings.save),
        ),
      ],
    );
  }
}

class ProfilePasswordDialog extends StatefulWidget {
  const ProfilePasswordDialog({super.key, required this.strings});

  final ProfileStrings strings;

  @override
  State<ProfilePasswordDialog> createState() => _ProfilePasswordDialogState();
}

class _ProfilePasswordDialogState extends State<ProfilePasswordDialog> {
  final _currentController = TextEditingController();
  final _nextController = TextEditingController();

  @override
  void dispose() {
    _currentController.dispose();
    _nextController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = widget.strings;
    return AlertDialog(
      title: Text(strings.changePassword),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            key: const Key('profile-current-password'),
            controller: _currentController,
            obscureText: true,
            decoration: InputDecoration(labelText: strings.currentPassword),
          ),
          TextField(
            key: const Key('profile-new-password'),
            controller: _nextController,
            obscureText: true,
            decoration: InputDecoration(labelText: strings.newPassword),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(strings.cancel)),
        TextButton(
          key: const Key('profile-password-save'),
          onPressed: () {
            final currentPassword = _currentController.text;
            final newPassword = _nextController.text;
            if (currentPassword.isEmpty || newPassword.isEmpty) {
              return;
            }
            Navigator.pop(context, (currentPassword: currentPassword, newPassword: newPassword));
          },
          child: Text(strings.save),
        ),
      ],
    );
  }
}

class ProfileDeleteDialog extends StatefulWidget {
  const ProfileDeleteDialog({super.key, required this.strings, required this.requirePassword});

  final ProfileStrings strings;
  final bool requirePassword;

  @override
  State<ProfileDeleteDialog> createState() => _ProfileDeleteDialogState();
}

class _ProfileDeleteDialogState extends State<ProfileDeleteDialog> {
  final _passwordController = TextEditingController();

  @override
  void dispose() {
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = widget.strings;
    return AlertDialog(
      title: Text(strings.deleteAccountTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(strings.deleteAccountBody),
          if (widget.requirePassword) ...[
            const SizedBox(height: DesignTokens.spacingSm),
            TextField(
              key: const Key('profile-delete-password'),
              controller: _passwordController,
              obscureText: true,
              decoration: InputDecoration(labelText: strings.currentPassword),
            ),
          ],
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(strings.cancel)),
        TextButton(
          key: const Key('profile-delete-confirm'),
          onPressed: () {
            if (widget.requirePassword && _passwordController.text.isEmpty) {
              return;
            }
            Navigator.pop(context, _passwordController.text);
          },
          child: Text(strings.deleteAccountConfirm),
        ),
      ],
    );
  }
}
