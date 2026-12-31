import 'dart:convert';

import 'package:anyhoo_cli/src/kanban/codes.dart';
import 'package:test/test.dart';

import 'support.dart';

const _index = '''
# Demo

## Backlog

- [offline-sync](tasks/offline-sync.md)

## In Progress

- [slang](tasks/slang.md)

## Done

- [old](tasks/old.md)
''';

void main() {
  late TestProject project;

  setUp(() {
    project = TestProject()
      ..write('.kanbn/index.md', _index)
      ..write('.kanbn/tasks/offline-sync.md', '---\n---\n\n# Offline sync\n');
  });
  tearDown(() => project.delete());

  test('codes are three letters and do not change when a card is added', () {
    final before = shortCodes(['offline-sync']);
    final after = shortCodes(['offline-sync', 'slang']);
    expect(after['offline-sync'], before['offline-sync']);
    expect(after['offline-sync'], hasLength(3));
  });

  test('cards that share three letters both get longer codes', () {
    final seen = <String, String>{};
    late final List<String> pair;
    for (var i = 0; ; i++) {
      final prefix = fullCode('card-$i').substring(0, 3);
      if (seen[prefix] case final other?) {
        pair = [other, 'card-$i'];
        break;
      }
      seen[prefix] = 'card-$i';
    }
    final codes = shortCodes(pair);
    expect(codes.values.map((c) => c.length), everyElement(greaterThan(3)));
    expect(codes.values.toSet(), hasLength(2));
  });

  test('list leaves finished cards out unless asked', () async {
    expect(await project.anyhoo(['kanban', 'list', '--json']), 0);
    final board = (jsonDecode('${project.out}') as List<Object?>).single as Map<String, Object?>;
    final cards = (board['cards']! as List<Object?>).cast<Map<String, Object?>>();
    expect(cards.map((c) => c['title']), ['Offline sync', 'slang']);
  });

  test('list can leave columns out', () async {
    expect(await project.anyhoo(['kanbn', 'list', '--exclude', 'backlog', '--json']), 0);
    final board = (jsonDecode('${project.out}') as List<Object?>).single as Map<String, Object?>;
    expect(board['columns'], ['In Progress', 'Done']);
    final cards = (board['cards']! as List<Object?>).cast<Map<String, Object?>>();
    expect(cards.map((c) => c['title']), ['slang']);

    expect(await project.anyhoo(['kanbn', 'list', '-x', 'backlgo']), 1);
    expect('${project.err}', contains('No column called'));
  });

  test('move asks kanbn to move the card, matching the column loosely', () async {
    project.processes.outputs['kanbn version'] = '1';
    final code = shortCodes(['offline-sync', 'slang', 'old'])['offline-sync']!;
    expect(await project.anyhoo(['kanbn', 'move', code, 'progress']), 0);
    expect(project.processes.calls.single.command, 'kanbn move offline-sync -c In Progress');
  });

  test('move falls back to npx without kanbn', () async {
    expect(await project.anyhoo(['kanban', 'move', 'old', 'backlog']), 0);
    expect(project.processes.calls.single.command, 'npx @basementuniverse/kanbn move old -c Backlog');
  });

  test('an unknown card or column moves nothing', () async {
    expect(await project.anyhoo(['kanban', 'move', 'zzzzzzzz', 'done']), 1);
    expect(await project.anyhoo(['kanban', 'move', 'old', 'nowhere']), 1);
    expect(project.processes.calls, isEmpty);
  });

  test('a workspace project can be named', () async {
    project.write('home/.config/anyhoo/workspace.yaml', 'projects:\n  - ${project.root}\n');
    final name = project.root.split('/').last;
    project.processes.outputs['kanbn version'] = '1';
    expect(await project.anyhoo(['kanban', 'move', '$name:old', 'backlog']), 0);
    expect(project.processes.calls.single.workingDirectory, project.root);
  });
}
