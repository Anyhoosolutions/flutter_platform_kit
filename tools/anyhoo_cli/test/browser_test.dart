import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import 'support.dart';

void main() {
  late TestProject project;

  setUp(() {
    project = TestProject()..write('.anyhoo/project.yaml', 'urls:\n  site: https://site.example\n');
  });
  tearDown(() => project.delete());

  void config(String yaml) => project.write('home/.config/anyhoo/config.yaml', yaml);

  Future<String> open(List<String> args, {String os = 'macos'}) async {
    expect(await project.anyhoo(['open', 'site', ...args], os: os), 0, reason: '${project.err}');
    return project.processes.calls.last.command;
  }

  test('without a config the system default opens it', () async {
    expect(await open([]), 'open https://site.example');
    expect(await open([], os: 'linux'), 'xdg-open https://site.example');
  });

  test('uses the browser and profile from the config, by folder name', () async {
    config('browser: chrome\nprofile: Work\n');
    project.write(
      'home/Library/Application Support/Google/Chrome/Local State',
      '{"profile": {"info_cache": {"Profile 2": {"name": "Work"}}}}',
    );
    expect(await open([]), 'open -na Google Chrome --args --profile-directory=Profile 2 https://site.example');
  });

  test('opens Helium with a profile named as it shows it', () async {
    config('browser: helium\nprofile: Work\n');
    project.write(
      'home/Library/Application Support/net.imput.helium/Local State',
      '{"profile": {"info_cache": {"Profile 1": {"name": "Work"}}}}',
    );
    expect(await open([]), 'open -na Helium --args --profile-directory=Profile 1 https://site.example');
    project.write('home/.config/anyhoo/config.yaml', 'browser: helium\n');
    expect(await open([], os: 'linux'), 'helium https://site.example');
  });

  test('a project can have its own profile', () async {
    config('browser: brave\nprofile: Home\nprojects:\n  - path: ${project.root}\n    profile: Work\n');
    expect(await open([], os: 'linux'), 'brave-browser --profile-directory=Work https://site.example');
  });

  test('another browser on the command line drops the configured profile', () async {
    config('browser: chrome\nprofile: Work\n');
    expect(await open(['--browser', 'firefox']), 'open -a Firefox https://site.example');
    expect(await open(['-b', 'firefox', '-p', 'dev'], os: 'linux'), 'firefox -P dev https://site.example');
  });

  test('a Safari profile is refused', () async {
    config('browser: safari\nprofile: Work\n');
    expect(await project.anyhoo(['open', 'site'], os: 'macos'), 1);
    expect('${project.err}', contains('Safari'));
    expect(project.processes.calls, isEmpty);
  });

  test('an unknown browser in the config is an error', () async {
    config('browser: netscape\n');
    expect(await project.anyhoo(['open', 'site']), 1);
    expect('${project.err}', contains('netscape'));
  });

  group('secrets init', () {
    test('ignores the key and writes .sops.yaml', () async {
      final key = p.join(project.root, 'age-key.txt');
      project.processes.outputs['age-keygen -o $key'] = '';
      project.processes.outputs['age-keygen -y $key'] = 'age1public\n';
      expect(await project.anyhoo(['secrets', 'init']), 0, reason: '${project.err}');
      expect(File(p.join(project.root, '.gitignore')).readAsStringSync(), 'age-key.txt\n');
      expect(File(p.join(project.root, '.sops.yaml')).readAsStringSync(), contains('age1public'));
    });

    test('fills in the placeholder .sops.yaml of a new app', () async {
      final key = p.join(project.root, 'age-key.txt');
      project.write('.sops.yaml', 'creation_rules:\n    age: PUBLIC_AGE_KEY\n');
      project.processes.outputs['age-keygen -o $key'] = '';
      project.processes.outputs['age-keygen -y $key'] = 'age1public\n';
      expect(await project.anyhoo(['secrets', 'init']), 0, reason: '${project.err}');
      expect(File(p.join(project.root, '.sops.yaml')).readAsStringSync(), contains('age1public'));
    });

    test('never replaces an existing key', () async {
      project.write('age-key.txt', 'secret');
      expect(await project.anyhoo(['secrets', 'init']), 1);
      expect(File(p.join(project.root, 'age-key.txt')).readAsStringSync(), 'secret');
    });
  });
}
