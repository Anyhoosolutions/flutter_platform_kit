import 'package:path/path.dart' as p;
import 'package:test/test.dart';

import 'support.dart';

void main() {
  late TestProject project;

  setUp(() => project = TestProject()..write('.anyhoo/project.yaml', 'urls: {}\n'));
  tearDown(() => project.delete());

  void central() {
    project.write('central/apps/app/tool/health.dart', '');
    project.write('home/.config/anyhoo/config.yaml', 'projects:\n  - ${p.join(project.root, 'central')}\n');
  }

  test('runs the script in the Central checkout on this project', () async {
    central();
    expect(await project.anyhoo(['health', '--json', '--min', '80']), 0, reason: '${project.err}');
    final call = project.processes.calls.last;
    expect(call.command, 'dart run tool/health.dart --json --min=80 ${project.root}');
    expect(call.workingDirectory, p.join(project.root, 'central', 'apps', 'app'));
  });

  test('--all checks every configured project', () async {
    central();
    expect(await project.anyhoo(['health', '--all']), 0, reason: '${project.err}');
    expect(project.processes.calls.last.command, endsWith(p.join(project.root, 'central')));
  });

  test('says what is missing without a Central checkout', () async {
    expect(await project.anyhoo(['health']), 1);
    expect('${project.err}', contains('anyhoocentral'));
  });
}
