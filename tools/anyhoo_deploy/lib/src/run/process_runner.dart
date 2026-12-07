import 'dart:convert';
import 'dart:io';

/// Seam over running external commands (flutter, firebase, git, sh).
abstract class ProcessRunner {
  /// Runs [command] (executable + args, no shell) and returns its exit code.
  /// Every output line (stdout and stderr) goes to [onLine].
  Future<int> run(
    List<String> command, {
    required String workingDirectory,
    Map<String, String> environment = const {},
    void Function(String line)? onLine,
  });
}

class SystemProcessRunner implements ProcessRunner {
  @override
  Future<int> run(
    List<String> command, {
    required String workingDirectory,
    Map<String, String> environment = const {},
    void Function(String line)? onLine,
  }) async {
    final Process process;
    try {
      process = await Process.start(
        command.first,
        command.sublist(1),
        workingDirectory: workingDirectory,
        environment: environment,
      );
    } on ProcessException catch (e) {
      onLine?.call('Could not start "${command.first}": ${e.message}');
      return 127;
    }
    Future<void> pump(Stream<List<int>> s) => s
        .transform(utf8.decoder)
        .transform(const LineSplitter())
        .forEach((l) => onLine?.call(l));
    await Future.wait([pump(process.stdout), pump(process.stderr)]);
    return process.exitCode;
  }
}
