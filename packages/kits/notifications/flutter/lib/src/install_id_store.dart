import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';

/// Keeps one random id per app install, so a device registration has a stable
/// document id even when the FCM token changes.
class InstallIdStore {
  InstallIdStore({Random? random}) : _random = random ?? Random.secure();

  static const preferencesKey = 'anyhoo_notifications_install_id';

  final Random _random;

  Future<String> getOrCreate() async {
    final prefs = await SharedPreferences.getInstance();
    final existing = prefs.getString(preferencesKey);
    if (existing != null && existing.isNotEmpty) return existing;
    final created = _newId();
    await prefs.setString(preferencesKey, created);
    return created;
  }

  /// A random version 4 UUID.
  String _newId() {
    final bytes = List<int>.generate(16, (_) => _random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
        '${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }
}
