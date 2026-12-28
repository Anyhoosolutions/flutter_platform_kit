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
    // `dart test` runs this in the Firestore rules workflow, and `build --check` there uses bundled() too.
    skip: Platform.environment.containsKey('FLUTTER_TEST')
        ? 'Isolate.resolvePackageUri is unsupported in flutter test'
        : false,
    () async {
      final bundled = await RulesBuilder.bundled();
      expect(bundled.availableFragments, containsAll(['auth', 'access_ids', 'collaboration', 'notifications']));
      final out = bundled.build(bundled.availableFragments.map((n) => '// @include $n').join('\n'), sourceName: 'all');
      expect(out, contains('function hasAccess(doc)'));
      expect(out, contains('match /inviteCodes/{code}'));
      expect(out, contains('match /users/{userId}/devices/{installId}'));
    },
  );
}
