import 'dart:convert';
import 'dart:io';

import 'package:anyhoo_firestore_rules/anyhoo_firestore_rules.dart';
import 'package:test/test.dart';

void main() {
  late Directory dir;
  late RulesBuilder builder;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('fragments');
    File('${dir.path}/auth.rules').writeAsStringSync('function a() {\n  return true;\n}\n');
    File('${dir.path}/dep.rules').writeAsStringSync('// Needs: auth\nfunction b() {\n  return a();\n}\n');
    builder = RulesBuilder(fragmentsDir: dir.path);
  });

  tearDown(() => dir.deleteSync(recursive: true));

  test('replaces a marker with the fragment, indented to match', () {
    final out = builder.build('service {\n  // @include auth\n}\n', sourceName: 'app.rules');
    expect(out, contains('  // --- begin @include auth ---\n  function a() {\n    return true;\n  }\n'));
    expect(out, startsWith('// GENERATED FILE, DO NOT EDIT.'));
    expect(out, endsWith('}\n'));
  });

  test('keeps blank lines empty and a trailing comment on the marker is allowed', () {
    File('${dir.path}/auth.rules').writeAsStringSync('function a() {}\n\nfunction c() {}\n');
    final out = builder.build('  // @include auth // helpers\n', sourceName: 'app.rules');
    expect(out, contains('  function a() {}\n\n  function c() {}'));
  });

  test('drops the Needs line and accepts a satisfied dependency', () {
    final out = builder.build('// @include dep\n// @include auth\n', sourceName: 'app.rules');
    expect(out, isNot(contains('Needs:')));
    expect(out, contains('function b()'));
  });

  test('fails when a needed fragment is missing', () {
    expect(
      () => builder.build('// @include dep\n', sourceName: 'app.rules'),
      throwsA(isA<RulesBuildException>().having((e) => e.message, 'message', contains('needs "auth"'))),
    );
  });

  test('fails on an unknown fragment and lists the available ones', () {
    expect(
      () => builder.build('// @include nope\n', sourceName: 'app.rules'),
      throwsA(
        isA<RulesBuildException>().having(
          (e) => e.message,
          'message',
          allOf(contains('unknown'), contains('auth, dep')),
        ),
      ),
    );
  });

  test('fails when a fragment is included twice', () {
    expect(
      () => builder.build('// @include auth\n// @include auth\n', sourceName: 'app.rules'),
      throwsA(isA<RulesBuildException>()),
    );
  });

  test(
    'the shipped fragments all build together',
    // `flutter test` (melos runs it for every package) has no Isolate.resolvePackageUri, which bundled() needs.
    // `dart test` runs this in the Firestore rules workflow, and `build --check` there uses discover() too.
    skip: Platform.environment.containsKey('FLUTTER_TEST')
        ? 'Isolate.resolvePackageUri is unsupported in flutter test'
        : false,
    () async {
      final bundled = await RulesBuilder.bundled();
      expect(bundled.availableFragments, ['access_ids', 'auth']);
      // collaboration and notifications are shipped by their kits and found through the package config.
      final builder = await RulesBuilder.discover();
      expect(builder.availableFragments, containsAll(['auth', 'access_ids', 'collaboration', 'notifications']));
      final out = builder.build(builder.availableFragments.map((n) => '// @include $n').join('\n'), sourceName: 'all');
      expect(out, contains('function hasAccess(doc)'));
      expect(out, contains('match /inviteCodes/{code}'));
      expect(out, contains('match /users/{userId}/devices/{installId}'));
    },
  );

  group('fragments from other packages', () {
    late Directory root;

    /// Writes `<root>/<package>/rules/fragments/<name>.rules` for each entry and a package config listing them.
    Uri writeWorkspace(Map<String, Map<String, String>> packages, {List<String> extraPackages = const []}) {
      for (final MapEntry(key: package, value: fragments) in packages.entries) {
        for (final MapEntry(key: name, value: text) in fragments.entries) {
          final file = File('${root.path}/$package/rules/fragments/$name.rules')..createSync(recursive: true);
          file.writeAsStringSync(text);
        }
      }
      final config = File('${root.path}/.dart_tool/package_config.json')..createSync(recursive: true);
      config.writeAsStringSync(
        jsonEncode({
          'configVersion': 2,
          'packages': [
            for (final name in [...packages.keys, ...extraPackages])
              {'name': name, 'rootUri': '../$name', 'packageUri': 'lib/'},
          ],
        }),
      );
      return config.uri;
    }

    RulesBuilder builderFor(Uri config) => RulesBuilder.withSources([
      FragmentSource(package: RulesBuilder.bundledPackage, dir: dir.path),
      ...RulesBuilder.discoverSources(config),
    ]);

    setUp(() => root = Directory.systemTemp.createTempSync('workspace'));
    tearDown(() => root.deleteSync(recursive: true));

    test('includes a fragment that a dependency ships, by its flat name', () {
      final config = writeWorkspace({
        'kit_models': {'kit': 'function k() {\n  return a();\n}\n'},
      });
      final out = builderFor(config).build('// @include auth\n// @include kit\n', sourceName: 'app.rules');
      expect(out, contains('// --- begin @include kit ---\nfunction k() {'));
    });

    test('a fragment can need one from another package', () {
      final config = writeWorkspace({
        'kit_models': {'kit': '// Needs: auth\nfunction k() {}\n'},
      });
      final builder = builderFor(config);
      expect(builder.build('// @include auth\n// @include kit\n', sourceName: 'app.rules'), contains('function k()'));
      expect(
        () => builder.build('// @include kit\n', sourceName: 'app.rules'),
        throwsA(isA<RulesBuildException>().having((e) => e.message, 'message', contains('needs "auth"'))),
      );
    });

    test('a package without rules/fragments contributes nothing and the unknown error names the providing package', () {
      final config = writeWorkspace(
        {
          'kit_models': {'kit': 'function k() {}\n'},
        },
        extraPackages: ['plain_package'],
      );
      final builder = builderFor(config);
      expect(builder.availableFragments, ['auth', 'dep', 'kit']);
      expect(
        () => builder.build('// @include nope\n', sourceName: 'app.rules'),
        throwsA(
          isA<RulesBuildException>().having((e) => e.message, 'message', contains('auth, dep, kit (kit_models).')),
        ),
      );
    });

    test('the same name in two packages fails and names both, and the qualified form picks one', () {
      final config = writeWorkspace({
        'one': {'shared': 'function one() {}\n'},
        'two': {'shared': 'function two() {}\n'},
      });
      final builder = builderFor(config);
      expect(
        () => builder.build('// @include shared\n', sourceName: 'app.rules'),
        throwsA(
          isA<RulesBuildException>().having(
            (e) => e.message,
            'message',
            allOf(
              contains('provided by one and two'),
              contains('// @include one:shared'),
              contains('// @include two:shared'),
            ),
          ),
        ),
      );
      final out = builder.build('// @include two:shared\n', sourceName: 'app.rules');
      expect(out, contains('function two()'));
      expect(out, isNot(contains('function one()')));
      expect(out, contains('// --- begin @include shared ---'));
    });

    test('a bundled fragment can be qualified with this package name', () {
      final config = writeWorkspace({
        'one': {'auth': 'function other() {}\n'},
      });
      final builder = builderFor(config);
      expect(
        () => builder.build('// @include auth\n', sourceName: 'app.rules'),
        throwsA(
          isA<RulesBuildException>().having((e) => e.message, 'message', contains('anyhoo_firestore_rules and one')),
        ),
      );
      expect(
        builder.build('// @include anyhoo_firestore_rules:auth\n', sourceName: 'app.rules'),
        contains('function a()'),
      );
    });

    test('a qualified name for the wrong package is unknown', () {
      final config = writeWorkspace({
        'one': {'x': 'function x() {}\n'},
      });
      expect(
        () => builderFor(config).build('// @include two:x\n', sourceName: 'app.rules'),
        throwsA(isA<RulesBuildException>().having((e) => e.message, 'message', contains('unknown fragment "two:x"'))),
      );
    });

    test('a missing package config is an error that says what to run', () {
      expect(
        () => RulesBuilder.discoverSources(Uri.file('${root.path}/nope/package_config.json')),
        throwsA(isA<RulesBuildException>().having((e) => e.message, 'message', contains('dart pub get'))),
      );
    });

    test('the output for an app that uses only bundled fragments does not change', () async {
      final config = writeWorkspace({
        'kit_models': {'kit': 'function k() {}\n'},
      });
      const source = 'service {\n  // @include auth\n}\n';
      expect(
        builderFor(config).build(source, sourceName: 'app.rules'),
        RulesBuilder(fragmentsDir: dir.path).build(source, sourceName: 'app.rules'),
      );
    });
  });
}
