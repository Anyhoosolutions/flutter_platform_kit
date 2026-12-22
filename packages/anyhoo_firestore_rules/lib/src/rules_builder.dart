import 'dart:io';
import 'dart:isolate';

import 'package:path/path.dart' as p;

/// Thrown when the source file cannot be turned into a rules file.
class RulesBuildException implements Exception {
  RulesBuildException(this.message);
  final String message;

  @override
  String toString() => 'RulesBuildException: $message';
}

/// Expands `// @include <fragment>` lines in an app's rules source.
///
/// A marker must be alone on its line (indentation and a trailing `// comment` are fine).
/// The fragment text replaces the marker, indented to match it. A fragment may start with
/// `// Needs: a, b` to say which other fragments it relies on; that line is dropped from the
/// output and the build fails if a needed fragment is not included too.
class RulesBuilder {
  RulesBuilder({required this.fragmentsDir});

  /// Builds with the fragments that ship in this package.
  static Future<RulesBuilder> bundled() async {
    final uri = await _packageRoot();
    return RulesBuilder(fragmentsDir: p.join(uri, 'fragments'));
  }

  final String fragmentsDir;

  static final _marker = RegExp(
    r'^(\s*)//\s*@include\s+([A-Za-z0-9_]+)\s*(//.*)?$',
  );
  static final _needs = RegExp(r'^//\s*Needs:\s*(.*)$');

  /// Names of the fragments available in [fragmentsDir].
  List<String> get availableFragments {
    final dir = Directory(fragmentsDir);
    if (!dir.existsSync()) return [];
    return dir
        .listSync()
        .whereType<File>()
        .where((f) => f.path.endsWith('.rules'))
        .map((f) => p.basenameWithoutExtension(f.path))
        .toList()
      ..sort();
  }

  /// Returns the generated rules for [source]. [sourceName] is only used in the header.
  String build(String source, {required String sourceName}) {
    final included = <String>[];
    final needs = <String, List<String>>{};
    final out = <String>[
      '// GENERATED FILE, DO NOT EDIT.',
      '// Source: $sourceName. Regenerate with: dart run anyhoo_firestore_rules:build',
    ];

    final lines = source.split('\n');
    for (var i = 0; i < lines.length; i++) {
      final line = lines[i].replaceFirst(RegExp(r'\r$'), '');
      final match = _marker.firstMatch(line);
      if (match == null) {
        out.add(line);
        continue;
      }
      final indent = match.group(1)!;
      final name = match.group(2)!;
      if (included.contains(name)) {
        throw RulesBuildException(
          '$sourceName:${i + 1}: fragment "$name" is included twice.',
        );
      }
      final file = File(p.join(fragmentsDir, '$name.rules'));
      if (!file.existsSync()) {
        throw RulesBuildException(
          '$sourceName:${i + 1}: unknown fragment "$name". Available: ${availableFragments.join(', ')}.',
        );
      }
      included.add(name);
      out.add('$indent// --- begin @include $name ---');
      for (final raw in file.readAsStringSync().trimRight().split('\n')) {
        final needsMatch = _needs.firstMatch(raw);
        if (needsMatch != null) {
          needs[name] = needsMatch
              .group(1)!
              .split(',')
              .map((s) => s.trim())
              .where((s) => s.isNotEmpty)
              .toList();
          continue;
        }
        out.add(raw.isEmpty ? '' : '$indent$raw');
      }
      out.add('$indent// --- end @include $name ---');
    }

    for (final entry in needs.entries) {
      for (final needed in entry.value) {
        if (!included.contains(needed)) {
          throw RulesBuildException(
            '$sourceName: fragment "${entry.key}" needs "$needed". Add "// @include $needed".',
          );
        }
      }
    }

    return '${out.join('\n').trimRight()}\n';
  }

  static Future<String> _packageRoot() async {
    // Resolved through the package config so it works for path, git and pub-workspace dependencies.
    final lib = await _resolveLib();
    return p.dirname(lib);
  }

  static Future<String> _resolveLib() async {
    final resolved = await Isolate.resolvePackageUri(
      Uri.parse('package:anyhoo_firestore_rules/'),
    );
    if (resolved == null) {
      throw RulesBuildException(
        'Cannot locate the anyhoo_firestore_rules package.',
      );
    }
    return p.normalize(resolved.toFilePath());
  }
}
