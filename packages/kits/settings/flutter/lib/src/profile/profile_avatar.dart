import 'package:anyhoo_design_system/anyhoo_design_system.dart';
import 'package:flutter/material.dart';

/// One or two capital letters for the avatar fallback: from the name, else the email, else `?`.
String profileInitials(String displayName, String email) {
  final source = displayName.trim().isNotEmpty ? displayName.trim() : email.trim();
  if (source.isEmpty) {
    return '?';
  }
  final parts = source.split(RegExp(r'\s+')).where((part) => part.isNotEmpty).toList();
  if (parts.length >= 2) {
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }
  return parts.first[0].toUpperCase();
}

class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({super.key, required this.displayName, required this.email, required this.photoUrl});

  final String displayName;
  final String email;
  final String photoUrl;

  @override
  Widget build(BuildContext context) {
    final fallback = _Initials(initials: profileInitials(displayName, email));
    if (photoUrl.isEmpty) {
      return fallback;
    }
    return ClipOval(
      child: Image.network(
        photoUrl,
        width: 64,
        height: 64,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => fallback,
      ),
    );
  }
}

class _Initials extends StatelessWidget {
  const _Initials({required this.initials});

  final String initials;

  @override
  Widget build(BuildContext context) {
    final surface = context.surface;
    return CircleAvatar(
      radius: 32,
      backgroundColor: surface.containerHighest,
      child: Text(initials, style: TextStyle(color: surface.primaryText)),
    );
  }
}
