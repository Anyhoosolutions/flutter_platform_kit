import 'dart:io';

import 'package:anyhoo_deploy/anyhoo_deploy.dart';
import 'package:test/test.dart';

void main() {
  group('DeployConfig', () {
    test('parses the example config', () {
      final c = DeployConfig.load('example/deploy.yaml');
      expect(c.appDirectory, 'apps/app');
      expect(c.defaultFlavor, 'prod');
      expect(c.flavors.keys, ['prod', 'staging']);
      expect(c.flavor('staging').android!.flavor, 'staging');
      expect(c.flavor(null).name, 'prod');
      expect(c.tagDeploys, [
        const TagDeploy(DeployTarget.android, 'prod'),
        const TagDeploy(DeployTarget.ios, 'prod'),
        const TagDeploy(DeployTarget.web, 'prod'),
      ]);
      expect(c.backend!.products, ['functions', 'firestore', 'storage']);
      expect(c.backend!.functions.single.path, 'functions');
      expect(c.backend!.functions.single.install, 'npm ci');
      expect(c.pubGet, isTrue);
      expect(c.beforeBuild, isEmpty);
      expect(c.widgetbook!.hostingTarget, 'widgetbook');
      expect(c.flavor('prod').remoteConfig!.template,
          'remoteconfig.template.json');
      expect(c.flavor('staging').remoteConfig!.template,
          'remoteconfig.staging.json');
      expect(c.secrets.decrypt, isTrue);
      expect(c.secrets.configFile, 'scripts/secrets-config.txt');
    });

    test('an empty remoteconfig: key means all defaults', () {
      final c = DeployConfig.parse('''
schema_version: 1
flavors:
  prod:
    target_file: lib/main.dart
    firebase_project_id: p
    remoteconfig:
''');
      expect(
          c.flavor('prod').remoteConfig!.template, defaultRemoteConfigTemplate);
      expect(c.flavor('prod').supports(DeployTarget.remoteconfig), isTrue);
    });

    test('macos: an empty block means defaults; it cannot be a tag deploy', () {
      final c = DeployConfig.parse('''
schema_version: 1
flavors:
  prod:
    target_file: lib/main.dart
    firebase_project_id: p
    macos:
''');
      expect(c.flavor('prod').macos!.installDir, defaultMacosInstallDir);
      expect(c.flavor('prod').macos!.flavor, isNull);
      expect(
          () => DeployConfig.parse('''
schema_version: 1
flavors:
  prod:
    target_file: lib/main.dart
    firebase_project_id: p
    macos:
tag_deploys:
  - macos:prod
'''),
          throwsA(isA<ConfigException>().having(
              (e) => e.toString(), 'message', contains('cannot be a tag'))));
    });

    test('testflight is local only and needs an export options plist', () {
      expect(
          () => DeployConfig.parse('''
schema_version: 1
flavors:
  prod:
    target_file: lib/main.dart
    firebase_project_id: p
    testflight: {bundle_id: com.x.app, flavor: prod}
'''),
          throwsA(isA<ConfigException>().having((e) => e.toString(), 'message',
              contains('export_options_plist'))));
      expect(
          () => DeployConfig.parse('''
schema_version: 1
flavors:
  prod:
    target_file: lib/main.dart
    firebase_project_id: p
    testflight: {bundle_id: com.x.app, export_options_plist: x.plist}
tag_deploys:
  - testflight:prod
'''),
          throwsA(isA<ConfigException>()
              .having((e) => e.toString(), 'message', contains('local only'))));
    });

    test('macos_testflight is local only and needs an export options plist',
        () {
      expect(
          () => DeployConfig.parse('''
schema_version: 1
flavors:
  prod:
    target_file: lib/main.dart
    firebase_project_id: p
    macos_testflight: {bundle_id: com.x.app, flavor: prod}
'''),
          throwsA(isA<ConfigException>().having((e) => e.toString(), 'message',
              contains('export_options_plist'))));
      expect(
          () => DeployConfig.parse('''
schema_version: 1
flavors:
  prod:
    target_file: lib/main.dart
    firebase_project_id: p
    macos_testflight: {bundle_id: com.x.app, export_options_plist: x.plist}
tag_deploys:
  - macosTestflight:prod
'''),
          throwsA(isA<ConfigException>()
              .having((e) => e.toString(), 'message', contains('local only'))));
      final c = DeployConfig.parse('''
schema_version: 1
flavors:
  prod:
    target_file: lib/main.dart
    firebase_project_id: p
    macos_testflight: {bundle_id: com.x.app, export_options_plist: x.plist, flavor: prod}
''');
      final t = c.flavor('prod').macosTestflight!;
      expect(t.archiveScheme, 'prod');
      expect(t.configuration, 'Release');
      expect(c.flavor('prod').supports(DeployTarget.macosTestflight), isTrue);
    });

    test('no secrets section means no decryption; the old script key is gone',
        () {
      final c = DeployConfig.parse('''
schema_version: 1
flavors:
  prod: {target_file: lib/main.dart, firebase_project_id: p}
''');
      expect(c.secrets.decrypt, isFalse);
      expect(
          () => DeployConfig.parse('''
schema_version: 1
secrets:
  decrypt_script: scripts/decrypt-secrets.sh
flavors:
  prod: {target_file: lib/main.dart, firebase_project_id: p}
'''),
          throwsA(isA<ConfigException>().having((e) => e.toString(), 'message',
              contains('secrets.decrypt_script: unknown key'))));
    });

    test('reports every issue at once, with paths', () {
      final text = '''
schema_version: 1
flavors:
  prod:
    firebase_project_id: p
    android:
      flavor: prod
      distribution_groupz: [a]
''';
      try {
        DeployConfig.parse(text);
        fail('expected ConfigException');
      } on ConfigException catch (e) {
        final msgs = e.issues.map((i) => i.toString()).toList();
        expect(msgs, contains('flavors.prod.target_file: is required'));
        expect(msgs,
            contains('flavors.prod.android.firebase_app_id: is required'));
        expect(msgs,
            contains('flavors.prod.android.distribution_groupz: unknown key'));
      }
    });

    test('rejects <FILL_IN> unless allowed', () {
      final text = File('example/deploy.yaml')
          .readAsStringSync()
          .replaceFirst('my-app-prod', '<FILL_IN>');
      expect(() => DeployConfig.parse(text), throwsA(isA<ConfigException>()));
      expect(DeployConfig.parse(text, allowPlaceholders: true).flavors,
          isNotEmpty);
    });

    test('rejects a schema newer than the tool', () {
      expect(
          () => DeployConfig.parse(
              'schema_version: 2\nflavors:\n  a:\n    target_file: x\n    firebase_project_id: p\n'),
          throwsA(isA<ConfigException>().having((e) => e.toString(), 'message',
              contains('upgrade anyhoo_deploy'))));
    });

    test('tag_deploys must reference existing sections', () {
      final text = '''
schema_version: 1
flavors:
  prod:
    target_file: lib/main.dart
    firebase_project_id: p
    web: {hosting_target: main}
tag_deploys: [android:prod, web:staging, bogus, backend:prod]
''';
      try {
        DeployConfig.parse(text);
        fail('expected ConfigException');
      } on ConfigException catch (e) {
        final msgs = e.issues.map((i) => i.message).join('\n');
        expect(msgs, contains('has no android section'));
        expect(msgs, contains("unknown flavor 'staging'"));
        expect(msgs, contains("must look like 'android:prod'"));
        expect(msgs, contains('needs a backend: section'));
      }
    });

    test('invalid YAML and a missing file are config errors', () {
      expect(() => DeployConfig.parse('a: [unclosed'),
          throwsA(isA<ConfigException>()));
      expect(() => DeployConfig.load('does/not/exist.yaml'),
          throwsA(isA<ConfigException>()));
    });
  });
}
