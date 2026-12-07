import 'package:yaml/yaml.dart';

import 'config_issue.dart';

/// Typed, issue-collecting view over one YAML map.
///
/// Every `string`/`map`/... call marks its key as known; [finish] reports the
/// leftovers as unknown keys, which catches typos like `hosting_targt`.
class ConfigReader {
  ConfigReader(this.path, Object? node, this.issues,
      {this.allowPlaceholders = false})
      : _map = _asMap(path, node, issues);

  final String path;
  final List<ConfigIssue> issues;
  final bool allowPlaceholders;
  final Map<String, Object?> _map;
  final Set<String> _used = {};

  static Map<String, Object?> _asMap(
      String path, Object? node, List<ConfigIssue> issues) {
    if (node == null) return {};
    if (node is YamlMap) {
      return {for (final e in node.entries) e.key.toString(): e.value};
    }
    issues.add(ConfigIssue(path, 'expected a mapping'));
    return {};
  }

  bool get isEmpty => _map.isEmpty;

  String _at(String key) => path.isEmpty ? key : '$path.$key';

  bool has(String key) => _map.containsKey(key);

  Iterable<String> get keys => _map.keys;

  void _issue(String key, String message) =>
      issues.add(ConfigIssue(_at(key), message));

  String? string(String key, {bool required = false, String? fallback}) {
    _used.add(key);
    final value = _map[key];
    if (value == null) {
      if (required) _issue(key, 'is required');
      return fallback;
    }
    if (value is! String && value is! num) {
      _issue(key, 'expected a string');
      return fallback;
    }
    final text = value.toString().trim();
    if (text == fillInPlaceholder && !allowPlaceholders) {
      _issue(key, 'is still $fillInPlaceholder; fill it in');
      return fallback;
    }
    if (text.isEmpty) {
      if (required) _issue(key, 'must not be empty');
      return fallback;
    }
    return text;
  }

  bool boolean(String key, {bool fallback = false}) {
    _used.add(key);
    final value = _map[key];
    if (value == null) return fallback;
    if (value is bool) return value;
    _issue(key, 'expected true or false');
    return fallback;
  }

  int? integer(String key, {bool required = false}) {
    _used.add(key);
    final value = _map[key];
    if (value == null) {
      if (required) _issue(key, 'is required');
      return null;
    }
    if (value is int) return value;
    _issue(key, 'expected a whole number');
    return null;
  }

  List<String> stringList(String key) {
    _used.add(key);
    final value = _map[key];
    if (value == null) return const [];
    if (value is! YamlList) {
      _issue(key, 'expected a list');
      return const [];
    }
    final out = <String>[];
    for (var i = 0; i < value.length; i++) {
      final item = value[i];
      if (item is! String || item.trim().isEmpty) {
        _issue('$key[$i]', 'expected a non-empty string');
        continue;
      }
      if (item.trim() == fillInPlaceholder && !allowPlaceholders) {
        _issue('$key[$i]', 'is still $fillInPlaceholder; fill it in');
        continue;
      }
      out.add(item.trim());
    }
    return out;
  }

  /// A nested mapping, or null when absent.
  ///
  /// With [presentIfEmpty], `key:` with no value counts as present and yields
  /// an empty reader (all defaults), e.g. `remoteconfig:`.
  ConfigReader? map(String key,
      {bool required = false, bool presentIfEmpty = false}) {
    _used.add(key);
    final value = _map[key];
    if (value == null) {
      if (presentIfEmpty && _map.containsKey(key)) {
        return ConfigReader(_at(key), null, issues,
            allowPlaceholders: allowPlaceholders);
      }
      if (required) _issue(key, 'is required');
      return null;
    }
    return ConfigReader(_at(key), value, issues,
        allowPlaceholders: allowPlaceholders);
  }

  /// A list of mappings (`key: [ {..}, {..} ]`); empty when absent.
  List<ConfigReader> mapList(String key) {
    _used.add(key);
    final value = _map[key];
    if (value == null) return const [];
    if (value is! YamlList) {
      _issue(key, 'expected a list');
      return const [];
    }
    return [
      for (var i = 0; i < value.length; i++)
        ConfigReader('${_at(key)}[$i]', value[i], issues,
            allowPlaceholders: allowPlaceholders),
    ];
  }

  /// Reports keys nobody asked for.
  void finish() {
    for (final key in _map.keys) {
      if (!_used.contains(key)) {
        _issue(key, 'unknown key');
      }
    }
  }
}
