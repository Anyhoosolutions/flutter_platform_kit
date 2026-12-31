import 'dart:io';

import 'package:args/command_runner.dart';

import 'src/cli/commands.dart';
import 'src/config/config_issue.dart';
import 'src/version/build_number.dart';

/// Runs `anyhoo_deploy <args>` and returns the exit code. Used by the
/// executable and by `anyhoo deploy`.
Future<int> runAnyhooDeploy(List<String> args) async {
  try {
    return await buildRunner().run(args) ?? 0;
  } on UsageException catch (e) {
    stderr.writeln(e);
    return 64;
  } on ConfigException catch (e) {
    stderr.writeln(e);
    return 1;
  } on FormatException catch (e) {
    stderr.writeln(e.message);
    return 1;
  } on ArgumentError catch (e) {
    stderr.writeln(e.message);
    return 1;
  } on StateError catch (e) {
    stderr.writeln(e.message);
    return 1;
  } on BuildNumberException catch (e) {
    stderr.writeln(e.message);
    return 1;
  }
}
