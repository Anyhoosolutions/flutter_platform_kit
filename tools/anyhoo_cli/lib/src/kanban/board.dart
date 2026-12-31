import 'dart:io';

import 'package:path/path.dart' as p;

import '../context.dart';
import 'codes.dart';

class Card {
  Card({required this.id, required this.title, required this.column, required this.code});

  /// The task file's name without `.md`, which is also kanbn's task id.
  final String id;
  final String title;
  final String column;
  final String code;
}

class Board {
  Board({required this.project, required this.root, required this.columns, required this.cards});

  /// What a project is called on the command line: its folder's name.
  static String nameOf(String root) => p.basename(p.normalize(root));

  /// Reads `<root>/.kanbn`.
  static Board load(String root) {
    final index = File(p.join(root, '.kanbn', 'index.md'));
    if (!index.existsSync()) throw CliException('No kanbn board in $root.');

    final columns = <String>[];
    final placed = <String, String>{};
    for (final line in index.readAsLinesSync()) {
      if (line.startsWith('## ')) {
        columns.add(line.substring(3).trim());
      } else if (columns.isNotEmpty) {
        final match = RegExp(r'^- \[.*\]\(tasks/(.+)\.md\)\s*$').firstMatch(line);
        if (match != null) placed[match.group(1)!] = columns.last;
      }
    }

    final codes = shortCodes(placed.keys);
    return Board(
      project: nameOf(root),
      root: root,
      columns: columns,
      cards: [
        for (final entry in placed.entries)
          Card(id: entry.key, title: _title(root, entry.key), column: entry.value, code: codes[entry.key]!),
      ],
    );
  }

  static String _title(String root, String id) {
    final file = File(p.join(root, '.kanbn', 'tasks', '$id.md'));
    if (file.existsSync()) {
      for (final line in file.readAsLinesSync()) {
        if (line.startsWith('# ')) return line.substring(2).trim();
      }
    }
    return id;
  }

  final String project;
  final String root;
  final List<String> columns;
  final List<Card> cards;

  /// The one card meant by [reference]: its id, its code or the start of its
  /// code. Null when there is none; an error when there are several.
  Card? find(String reference) {
    for (final card in cards) {
      if (card.id == reference) return card;
    }
    final wanted = reference.toLowerCase();
    if (wanted.length < minCodeLength) {
      throw CliException('A card code has at least $minCodeLength letters.');
    }
    final matches = cards.where((card) => fullCode(card.id).startsWith(wanted)).toList();
    if (matches.length > 1) {
      final list = matches.map((c) => '  ${c.code}  ${c.title}').join('\n');
      throw CliException('"$reference" matches several cards in $project:\n$list');
    }
    return matches.firstOrNull;
  }

  /// The column meant by [name]: an exact match ignoring case, or the only one
  /// that contains it.
  String column(String name) {
    final wanted = name.toLowerCase();
    var matches = columns.where((c) => c.toLowerCase() == wanted).toList();
    if (matches.isEmpty) matches = columns.where((c) => c.toLowerCase().contains(wanted)).toList();
    if (matches.length != 1) {
      throw CliException('No single column matches "$name". Columns: ${columns.join(', ')}.');
    }
    return matches.single;
  }
}
