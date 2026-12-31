import 'dart:io';

import 'package:anyhoo_deploy/cli.dart';

Future<void> main(List<String> args) async {
  exitCode = await runAnyhooDeploy(args);
}
