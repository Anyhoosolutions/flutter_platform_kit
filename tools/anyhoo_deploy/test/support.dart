import 'package:anyhoo_deploy/anyhoo_deploy.dart';

class FakeRunner implements ProcessRunner {
  final List<List<String>> calls = [];
  final List<String> workingDirectories = [];
  final List<Map<String, String>> environments = [];

  /// Substring of the joined command → exit code.
  final Map<String, int> exitCodes = {};

  /// Runs before the command "completes" (create build outputs here).
  void Function(List<String> command, String cwd)? onRun;

  @override
  Future<int> run(
    List<String> command, {
    required String workingDirectory,
    Map<String, String> environment = const {},
    void Function(String line)? onLine,
  }) async {
    calls.add(command);
    workingDirectories.add(workingDirectory);
    environments.add(environment);
    onRun?.call(command, workingDirectory);
    onLine?.call('ran ${command.first}');
    final joined = command.join(' ');
    for (final e in exitCodes.entries) {
      if (joined.contains(e.key)) return e.value;
    }
    return 0;
  }

  List<String> get joined => [for (final c in calls) c.join(' ')];
}

/// Answers git calls from a table: first entry whose key the joined args
/// start with wins; anything else answers with an empty string.
class FakeGit implements GitClient {
  FakeGit([this.answers = const {}]);
  final Map<String, String> answers;
  final List<String> calls = [];

  @override
  Future<String> run(List<String> args) async {
    final joined = args.join(' ');
    calls.add(joined);
    for (final e in answers.entries) {
      if (joined.startsWith(e.key)) return e.value;
    }
    return '';
  }
}
