import 'dart:convert';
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

/// A folder of `<name>.rules` fragments and the package that provides it.
class FragmentSource {
  const FragmentSource({required this.package, required this.dir});

  final String package;
  final String dir;
}

/// Expands `// @include <fragment>` lines in an app's rules source.
///
/// A marker must be alone on its line (indentation and a trailing `// comment` are fine).
/// The fragment text replaces the marker, indented to match it. A fragment may start with
/// `// Needs: a, b` to say which other fragments it relies on; that line is dropped from the
/// output and the build fails if a needed fragment is not included too.
///
/// Fragments come from this package's own `fragments/` folder and from `rules/fragments/` in every package of the app's
/// package config (see [discover]). A name is flat (`// @include collaboration`). If two packages provide the same
/// name the build fails and asks for the qualified form `// @include <package>:<name>`.
class RulesBuilder {
  /// Builds with the fragments in a single folder.
  RulesBuilder({required String fragmentsDir}) : sources = [FragmentSource(package: bundledPackage, dir: fragmentsDir)];

  /// Builds with fragments from several packages.
  RulesBuilder.withSources(this.sources);

  /// Builds with the fragments that ship in this package only.
  static Future<RulesBuilder> bundled() async {
    final uri = await _packageRoot();
    return RulesBuilder(fragmentsDir: p.join(uri, 'fragments'));
  }

  /// Builds with this package's fragments plus the `rules/fragments/` folder of every package in [packageConfig].
  ///
  /// [packageConfig] defaults to the package config of the running program, which is the app's when started with
  /// `dart run anyhoo_firestore_rules:build`.
  static Future<RulesBuilder> discover({Uri? packageConfig}) async {
    final bundledDir = p.join(await _packageRoot(), 'fragments');
    final config = packageConfig ?? await Isolate.packageConfig;
    return RulesBuilder.withSources([
      FragmentSource(package: bundledPackage, dir: bundledDir),
      if (config != null) ...discoverSources(config),
    ]);
  }

  /// The `rules/fragments/` folders of the packages listed in the package config file at [packageConfig].
  ///
  /// `rootUri` entries are relative to the folder holding the config file, as the package config format defines.
  static List<FragmentSource> discoverSources(Uri packageConfig) {
    final file = File(packageConfig.toFilePath());
    if (!file.existsSync()) {
      throw RulesBuildException('Package config "${file.path}" does not exist. Run "dart pub get" first.');
    }
    final json = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
    final base = packageConfig;
    final found = <FragmentSource>[];
    for (final entry in (json['packages'] as List).cast<Map<String, dynamic>>()) {
      final name = entry['name'] as String;
      if (name == bundledPackage) continue;
      final root = base.resolve(entry['rootUri'] as String);
      final dir = p.join(root.toFilePath(), 'rules', 'fragments');
      if (Directory(dir).existsSync()) found.add(FragmentSource(package: name, dir: dir));
    }
    found.sort((a, b) => a.package.compareTo(b.package));
    return found;
  }

  /// The package that ships the bundled fragments.
  static const bundledPackage = 'anyhoo_firestore_rules';

  final List<FragmentSource> sources;

  static final _marker = RegExp(r'^(\s*)//\s*@include\s+(?:([A-Za-z0-9_]+):)?([A-Za-z0-9_]+)\s*(//.*)?$');
  static final _needs = RegExp(r'^//\s*Needs:\s*(.*)$');

  /// Every fragment as (package, name, file), sorted by name then package.
  List<({String package, String name, File file})> get _all {
    final all = <({String package, String name, File file})>[];
    for (final source in sources) {
      final dir = Directory(source.dir);
      if (!dir.existsSync()) continue;
      for (final f in dir.listSync().whereType<File>().where((f) => f.path.endsWith('.rules'))) {
        all.add((package: source.package, name: p.basenameWithoutExtension(f.path), file: f));
      }
    }
    all.sort((a, b) => a.name != b.name ? a.name.compareTo(b.name) : a.package.compareTo(b.package));
    return all;
  }

  /// Names of the fragments available, once each.
  List<String> get availableFragments => {for (final f in _all) f.name}.toList();

  /// Fragments for messages and `--list`: the name, plus its package when it does not come from this package.
  List<String> get describedFragments => [
    for (final f in _all) f.package == bundledPackage ? f.name : '${f.name} (${f.package})',
  ];

  File _resolve(String? package, String name, String where) {
    final all = _all;
    final matches = all.where((f) => f.name == name && (package == null || f.package == package)).toList();
    final label = package == null ? name : '$package:$name';
    if (matches.isEmpty) {
      throw RulesBuildException('$where: unknown fragment "$label". Available: ${describedFragments.join(', ')}.');
    }
    if (matches.length > 1) {
      final options = matches.map((f) => '"// @include ${f.package}:$name"').join(' or ');
      throw RulesBuildException(
        '$where: fragment "$name" is provided by ${matches.map((f) => f.package).join(' and ')}. Write $options.',
      );
    }
    return matches.single.file;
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
      final package = match.group(2);
      final name = match.group(3)!;
      if (included.contains(name)) {
        throw RulesBuildException('$sourceName:${i + 1}: fragment "$name" is included twice.');
      }
      final file = _resolve(package, name, '$sourceName:${i + 1}');
      included.add(name);
      out.add('$indent// --- begin @include $name ---');
      for (final raw in file.readAsStringSync().trimRight().split('\n')) {
        final needsMatch = _needs.firstMatch(raw);
        if (needsMatch != null) {
          needs[name] = needsMatch.group(1)!.split(',').map((s) => s.trim()).where((s) => s.isNotEmpty).toList();
          continue;
        }
        out.add(raw.isEmpty ? '' : '$indent$raw');
      }
      out.add('$indent// --- end @include $name ---');
    }

    for (final entry in needs.entries) {
      for (final needed in entry.value) {
        if (!included.contains(needed)) {
          throw RulesBuildException('$sourceName: fragment "${entry.key}" needs "$needed". Add "// @include $needed".');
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
    final resolved = await Isolate.resolvePackageUri(Uri.parse('package:anyhoo_firestore_rules/'));
    if (resolved == null) {
      throw RulesBuildException('Cannot locate the anyhoo_firestore_rules package.');
    }
    return p.normalize(resolved.toFilePath());
  }
}
