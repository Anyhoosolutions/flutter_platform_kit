import 'dart:convert';

import 'package:args/command_runner.dart';

import '../context.dart';
import '../kanban/board.dart';
import '../kanban/workspace.dart';

class KanbanCommand extends Command<int> {
  KanbanCommand(Context context) {
    addSubcommand(_List(context));
    addSubcommand(_Move(context));
  }

  @override
  String get name => 'kanban';

  @override
  List<String> get aliases => ['kanbn'];

  @override
  String get description => 'Show the boards and move cards.';
}

Future<Board> _currentBoard(Context context) async =>
    Board.load(await mainCheckout(context, context.directory) ?? context.directory);

class _List extends Command<int> {
  _List(this._context) {
    argParser
      ..addFlag('all', abbr: 'a', help: 'Every project in the workspace.', negatable: false)
      ..addFlag('done', help: 'Include finished cards.', negatable: false)
      ..addMultiOption('exclude', abbr: 'x', help: 'Columns to leave out, such as backlog.')
      ..addFlag('json', help: 'Machine-readable output.', negatable: false);
  }

  final Context _context;

  @override
  String get name => 'list';

  @override
  String get description => 'Show the cards of this project, or of all of them.';

  @override
  Future<int> run() async {
    final args = argResults!;
    final boards = <Board>[];
    if (args.flag('all')) {
      for (final root in workspaceProjects(_context)) {
        try {
          boards.add(Board.load(root));
        } on CliException catch (e) {
          _context.err.writeln(e.message);
        }
      }
    } else {
      boards.add(await _currentBoard(_context));
    }

    // `in progress`, `in-progress` and `InProgress` are the same column.
    String key(String column) => column.toLowerCase().replaceAll(RegExp(r'[\s_-]'), '');
    final excluded = args.multiOption('exclude').map(key).toSet();
    final unknown = excluded.difference({for (final board in boards) ...board.columns.map(key)});
    if (unknown.isNotEmpty && boards.isNotEmpty) throw CliException('No column called "${unknown.first}".');

    bool included(String column) => !excluded.contains(key(column));
    bool shown(Card card) => included(card.column) && (args.flag('done') || card.column.toLowerCase() != 'done');

    if (args.flag('json')) {
      _context.out.writeln(
        jsonEncode([
          for (final board in boards)
            {
              'project': board.project,
              'root': board.root,
              'columns': board.columns.where(included).toList(),
              'cards': [
                for (final card in board.cards.where(shown))
                  {'code': card.code, 'id': card.id, 'title': card.title, 'column': card.column},
              ],
            },
        ]),
      );
      return 0;
    }

    for (final board in boards) {
      if (args.flag('all')) _context.out.writeln('== ${board.project}');
      for (final column in board.columns) {
        final cards = board.cards.where((c) => c.column == column && shown(c)).toList();
        if (cards.isEmpty) continue;
        _context.out.writeln(column);
        for (final card in cards) {
          _context.out.writeln('  ${card.code}  ${card.title}');
        }
      }
    }
    return 0;
  }
}

class _Move extends Command<int> {
  _Move(this._context);

  final Context _context;

  @override
  String get name => 'move';

  @override
  String get description => 'Move a card to a column, e.g. `move qmf done`.';

  @override
  String get invocation => 'anyhoo kanban move [project:]<code> <column>';

  @override
  Future<int> run() async {
    final rest = argResults!.rest;
    if (rest.length < 2) usageException('Give a card and a column.');
    var reference = rest.first;
    // `In Progress` works with or without quotes.
    final columnName = rest.skip(1).join(' ');

    final Board board;
    final separator = reference.indexOf(':');
    if (separator > 0) {
      final project = reference.substring(0, separator);
      reference = reference.substring(separator + 1);
      final root = workspaceProjects(_context).where((r) => Board.nameOf(r) == project).firstOrNull;
      if (root == null) throw CliException('No project called "$project" in the workspace.');
      board = Board.load(root);
    } else {
      board = await _currentBoard(_context);
    }

    final card = board.find(reference);
    if (card == null) throw CliException('No card "$reference" in ${board.project}.');
    final column = board.column(columnName);
    if (column == card.column) {
      _context.out.writeln('"${card.title}" is already in $column.');
      return 0;
    }

    // kanbn does the writing, so its dates and file format stay its own.
    final installed = (await _context.processes.capture('kanbn', ['version'])).exitCode == 0;
    final code = await _context.processes.run(installed ? 'kanbn' : 'npx', [
      if (!installed) '@basementuniverse/kanbn',
      'move',
      card.id,
      '-c',
      column,
    ], workingDirectory: board.root);
    if (code == 0) _context.out.writeln('Moved "${card.title}": ${card.column} → $column');
    return code;
  }
}
