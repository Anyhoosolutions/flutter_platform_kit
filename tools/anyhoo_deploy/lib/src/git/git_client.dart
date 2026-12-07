import 'dart:io';

class GitException implements Exception {
  GitException(this.args, this.exitCode, this.stderr);
  final List<String> args;
  final int exitCode;
  final String stderr;
  @override
  String toString() =>
      'git ${args.join(' ')} failed ($exitCode): ${stderr.trim()}';
}

/// Seam over the git CLI so release-notes and tag logic can be tested without
/// a repository.
abstract class GitClient {
  /// Runs `git <args>` and returns stdout. Throws [GitException] on non-zero.
  Future<String> run(List<String> args);
}

class ProcessGitClient implements GitClient {
  ProcessGitClient({this.workingDirectory});

  final String? workingDirectory;

  @override
  Future<String> run(List<String> args) async {
    final result = await Process.run('git', args,
        workingDirectory: workingDirectory, stdoutEncoding: systemEncoding);
    if (result.exitCode != 0) {
      throw GitException(args, result.exitCode, result.stderr.toString());
    }
    return result.stdout.toString();
  }
}

/// Where the working tree is, recorded with every deploy.
class GitInfo {
  const GitInfo({
    required this.commit,
    required this.branch,
    required this.dirty,
  });

  final String commit;
  final String branch;

  /// Uncommitted changes were present: the deploy is not reproducible from
  /// the commit alone.
  final bool dirty;

  String get shortCommit => commit.length > 7 ? commit.substring(0, 7) : commit;
}

Future<GitInfo> readGitInfo(GitClient git) async {
  final commit = (await git.run(['rev-parse', 'HEAD'])).trim();
  var branch = (await git.run(['branch', '--show-current'])).trim();
  if (branch.isEmpty) branch = 'HEAD'; // detached, e.g. a tag checkout in CI
  final status = (await git.run(['status', '--porcelain'])).trim();
  return GitInfo(commit: commit, branch: branch, dirty: status.isNotEmpty);
}
