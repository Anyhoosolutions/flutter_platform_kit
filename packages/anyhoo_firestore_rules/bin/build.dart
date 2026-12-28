import 'dart:io';

import 'package:anyhoo_firestore_rules/anyhoo_firestore_rules.dart';

const _usage = '''
Builds firestore.rules from an app's rules source by expanding "// @include <fragment>" lines.

Usage: dart run anyhoo_firestore_rules:build [--input rules/app.rules] [--output firestore.rules] [--check] [--list]

  --input   the app's rules source (default rules/app.rules)
  --output  the generated file (default firestore.rules)
  --check   write nothing; exit 1 if the output file is missing or out of date (for CI)
  --list    print the fragments available to this app, with the package that provides each, and exit

Fragments come from this package and from rules/fragments/ in every package the app has resolved. If two packages
provide the same name, write // @include <package>:<name>.
''';

Future<void> main(List<String> args) async {
  var input = 'rules/app.rules';
  var output = 'firestore.rules';
  var check = false;
  var list = false;
  for (var i = 0; i < args.length; i++) {
    switch (args[i]) {
      case '--input':
        input = args[++i];
      case '--output':
        output = args[++i];
      case '--check':
        check = true;
      case '--list':
        list = true;
      case '-h' || '--help':
        stdout.write(_usage);
        return;
      default:
        stderr.write('Unknown argument "${args[i]}".\n$_usage');
        exitCode = 64;
        return;
    }
  }

  if (list) {
    try {
      (await RulesBuilder.discover()).describedFragments.forEach(stdout.writeln);
    } on RulesBuildException catch (e) {
      stderr.writeln(e.message);
      exitCode = 1;
    }
    return;
  }

  final source = File(input);
  if (!source.existsSync()) {
    stderr.writeln('Rules source "$input" does not exist.');
    exitCode = 66;
    return;
  }

  final String generated;
  try {
    generated = (await RulesBuilder.discover()).build(source.readAsStringSync(), sourceName: input);
  } on RulesBuildException catch (e) {
    stderr.writeln(e.message);
    exitCode = 1;
    return;
  }

  final target = File(output);
  if (check) {
    if (!target.existsSync() || target.readAsStringSync() != generated) {
      stderr.writeln('$output is out of date. Run: dart run anyhoo_firestore_rules:build');
      exitCode = 1;
    }
    return;
  }
  target.parent.createSync(recursive: true);
  target.writeAsStringSync(generated);
  stdout.writeln('Wrote $output from $input.');
}
