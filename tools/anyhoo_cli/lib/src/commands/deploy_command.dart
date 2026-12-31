import 'package:anyhoo_deploy/cli.dart' as deploy;
import 'package:args/args.dart';
import 'package:args/command_runner.dart';

/// `anyhoo deploy …` is `anyhoo_deploy …`, in this process.
class DeployCommand extends Command<int> {
  @override
  final ArgParser argParser = ArgParser.allowAnything();

  @override
  String get name => 'deploy';

  @override
  String get description => 'Build and release: everything anyhoo_deploy does (try `deploy --help`).';

  @override
  Future<int> run() => deploy.runAnyhooDeploy(argResults!.rest);
}
