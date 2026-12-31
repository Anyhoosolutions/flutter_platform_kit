import 'dart:io';

import 'package:anyhoo_cli/anyhoo_cli.dart';

Future<void> main(List<String> args) async {
  exitCode = await runAnyhoo(args, Context.system());
}
