import 'dart:io';

import 'package:anyhoo_deploy/src/cli/commands.dart';
import 'package:anyhoo_deploy/src/config/config_issue.dart';
import 'package:anyhoo_deploy/src/version/build_number.dart';
import 'package:args/command_runner.dart';

Future<void> main(List<String> args) async {
  try {
    exitCode = await buildRunner().run(args) ?? 0;
  } on UsageException catch (e) {
    stderr.writeln(e);
    exitCode = 64;
  } on ConfigException catch (e) {
    stderr.writeln(e);
    exitCode = 1;
  } on FormatException catch (e) {
    stderr.writeln(e.message);
    exitCode = 1;
  } on ArgumentError catch (e) {
    stderr.writeln(e.message);
    exitCode = 1;
  } on StateError catch (e) {
    stderr.writeln(e.message);
    exitCode = 1;
  } on BuildNumberException catch (e) {
    stderr.writeln(e.message);
    exitCode = 1;
  }
}
