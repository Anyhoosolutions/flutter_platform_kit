import 'dart:convert';

/// Remote Config publishing replaces the entire live template, so anything
/// edited in the console since the last deploy would be silently lost.
///
/// Compares what is live now with the template that was last deployed (the
/// baseline) and describes every difference. Empty means "nobody touched it".
List<String> remoteConfigDrift(
  Map<String, Object?> live,
  Map<String, Object?> baseline,
) {
  final out = <String>[];
  out.addAll(_diffMap(
      'parameter', _map(live['parameters']), _map(baseline['parameters'])));
  out.addAll(_diffMap('parameter group', _map(live['parameterGroups']),
      _map(baseline['parameterGroups'])));
  out.addAll(_diffNamed(
      'condition', _list(live['conditions']), _list(baseline['conditions'])));
  return out;
}

Map<String, Object?> _map(Object? v) =>
    v is Map ? v.map((k, v) => MapEntry(k.toString(), v)) : {};

List<Object?> _list(Object? v) => v is List ? v : const [];

String _canon(Object? v) => jsonEncode(_sorted(v));

Object? _sorted(Object? v) {
  if (v is Map) {
    final keys = v.keys.map((k) => k.toString()).toList()..sort();
    return {for (final k in keys) k: _sorted(v[k])};
  }
  if (v is List) return [for (final e in v) _sorted(e)];
  return v;
}

List<String> _diffMap(
    String kind, Map<String, Object?> live, Map<String, Object?> base) {
  final out = <String>[];
  for (final name in {...live.keys, ...base.keys}.toList()..sort()) {
    if (!live.containsKey(name)) {
      out.add('$kind "$name" was removed in the console');
    } else if (!base.containsKey(name)) {
      out.add('$kind "$name" was added in the console');
    } else if (_canon(live[name]) != _canon(base[name])) {
      out.add('$kind "$name" was changed in the console');
    }
  }
  return out;
}

List<String> _diffNamed(String kind, List<Object?> live, List<Object?> base) {
  Map<String, Object?> byName(List<Object?> l) => {
        for (final e in l)
          if (e is Map) '${e['name']}': e,
      };
  return _diffMap(kind, byName(live), byName(base));
}
