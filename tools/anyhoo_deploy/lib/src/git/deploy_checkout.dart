import 'dart:io';

import 'package:path/path.dart' as p;

import 'git_client.dart';

/// Raised when a deploy checkout cannot be prepared. The message is meant for
/// the person at the terminal.
class DeployCheckoutException implements Exception {
  DeployCheckoutException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// The directory a deploy runs in.
class DeployCheckout {
  const DeployCheckout({
    required this.root,
    required this.commit,
    required this.worktree,
    required this.mainRepo,
    this.worktreeDir,
    this.warnings = const [],
  });

  /// Repository root to deploy from (the worktree's, or the original).
  final String root;

  /// The commit being deployed.
  final String commit;

  /// True when [root] is the separate deploy worktree.
  final bool worktree;

  /// The main checkout (the same folder from any worktree). Its name is the
  /// project name used to find the age key.
  final String mainRepo;

  /// The worktree folder this run may remove when it is done. Null when the
  /// run is inside the worktree already (it cannot remove its own folder).
  final String? worktreeDir;

  final List<String> warnings;

  String get shortCommit => commit.length > 7 ? commit.substring(0, 7) : commit;
}

/// Where a deploy will run, for the plan and the log: the deploy worktree and
/// the commit in it, or the current directory.
class DeployCheckoutPlan {
  const DeployCheckoutPlan.inPlace(this.root) : worktree = false, commit = null, exists = true, note = null;

  const DeployCheckoutPlan.worktree({required this.root, required this.commit, required this.exists, this.note})
    : worktree = true;

  /// True when the deploy runs in a separate worktree.
  final bool worktree;

  /// The folder the deploy runs in (the worktree, or the current directory).
  final String root;

  /// Commit that will be deployed; null when it cannot be known yet (see
  /// [note]) or when deploying in place.
  final String? commit;

  /// Whether the worktree is already there. Otherwise the first deploy
  /// creates it.
  final bool exists;

  /// Why [commit] is unknown, or another thing to be aware of.
  final String? note;

  String? get shortCommit => commit == null ? null : (commit!.length > 7 ? commit!.substring(0, 7) : commit);

  /// One line for people.
  String describe() {
    if (!worktree) return 'the current directory, as it is ($root)';
    final what = commit == null ? 'a commit still to be chosen' : 'commit $shortCommit';
    return 'worktree $root at $what'
        '${exists ? '' : ' (created on first use)'}';
  }

  Map<String, Object?> toJson() => {
    'mode': worktree ? 'worktree' : 'in-place',
    'root': root,
    if (worktree) 'commit': commit,
    if (worktree) 'exists': exists,
    if (note != null) 'note': note,
  };
}

/// Where deploy worktrees live by default: `<repo parent>/.anyhoo-worktrees/<repo>`.
/// Next to the repo (not in it), so `git status` stays clean and the folder is
/// the same no matter which worktree the deploy was started from.
String defaultDeployWorktreeDir(String mainRepo) =>
    p.join(p.dirname(mainRepo), '.anyhoo-worktrees', p.basename(mainRepo));

/// Reports whether [branch] is a GitButler workspace branch, whose HEAD is a
/// merge of every applied branch, so it is not something to deploy.
bool isGitButlerWorkspace(String branch) => branch.startsWith('gitbutler/');

/// Works out where [prepareDeployCheckout] would deploy, changing nothing.
/// Used by `plan` and `--dry-run`, which must not create a worktree.
Future<DeployCheckoutPlan> describeDeployCheckout({
  required String root,
  required GitClient git,
  required GitClient Function(String directory) gitIn,
  String? ref,
  String? worktreeDir,

  /// For `deploy`, which uses the worktree as `build` left it: report the
  /// commit that is checked out there.
  bool useExisting = false,
}) async {
  final where = await _locate(root, git, worktreeDir);
  final path = p.normalize(p.join(where.dir, where.subPath));
  final exists = await _isRegisteredWorktree(git, where.dir);
  if (await _samePath(where.topLevel, where.dir)) {
    final head = (await git.run(['rev-parse', 'HEAD'])).trim();
    return DeployCheckoutPlan.worktree(root: root, commit: head, exists: true);
  }
  if (useExisting && exists) {
    final head = (await gitIn(where.dir).run(['rev-parse', 'HEAD'])).trim();
    return DeployCheckoutPlan.worktree(root: path, commit: head, exists: true);
  }
  String? commit;
  String? note;
  if (ref == null) {
    final branch = (await git.run(['branch', '--show-current'])).trim();
    if (isGitButlerWorkspace(branch)) {
      note =
          'HEAD is the GitButler workspace: pass --commit <hash|branch> '
          'to deploy.';
    } else {
      commit = await _tryResolve(git, 'HEAD');
    }
  } else {
    commit = await _tryResolve(git, ref);
    if (commit == null) note = '"$ref" is not a commit in this repository.';
  }
  return DeployCheckoutPlan.worktree(root: path, commit: commit, exists: exists, note: note);
}

Future<String?> _tryResolve(GitClient git, String ref) async {
  try {
    return (await git.run(['rev-parse', '--verify', '$ref^{commit}'])).trim();
  } on GitException {
    return null;
  }
}

typedef _Location = ({String topLevel, String mainRepo, String dir, String subPath});

Future<_Location> _locate(String root, GitClient git, String? worktreeDir) async {
  final topLevel = await _realPath((await git.run(['rev-parse', '--show-toplevel'])).trim());
  final commonDir = await _realPath(
    (await git.run(['rev-parse', '--path-format=absolute', '--git-common-dir'])).trim(),
  );
  final mainRepo = p.basename(commonDir) == '.git' ? p.dirname(commonDir) : topLevel;
  final dir = p.normalize(p.absolute(worktreeDir ?? defaultDeployWorktreeDir(mainRepo)));
  final subPath = p.relative(await _realPath(root), from: topLevel);
  return (topLevel: topLevel, mainRepo: mainRepo, dir: dir, subPath: subPath);
}

/// Prepares a separate checkout of one commit to deploy from.
///
/// A deploy can then run while the main checkout keeps its running emulators
/// and `build_runner watch` (they lock `.dart_tool`), and a deploy never picks
/// up uncommitted changes. Every call starts from a fresh worktree: one left
/// behind by an earlier `build` is removed and created again, so nothing
/// (not even ignored files such as `.dart_tool`) leaks from one deploy into
/// the next. [removeDeployCheckout] cleans it up once the deploy is done.
///
/// [ref] is anything git can resolve to a commit (hash, branch, tag). Without
/// it the current `HEAD` is used, except under GitButler, where `HEAD` is the
/// workspace merge commit and a ref must be given.
///
/// With [create] false the worktree must already exist and is used as it is
/// (for `deploy`, which uploads what an earlier `build` made there).
Future<DeployCheckout> prepareDeployCheckout({
  required String root,
  required GitClient git,
  required GitClient Function(String directory) gitIn,
  String? ref,
  String? worktreeDir,
  bool create = true,
}) async {
  final where = await _locate(root, git, worktreeDir);
  final topLevel = where.topLevel;
  final mainRepo = where.mainRepo;
  final dir = where.dir;
  final subPath = where.subPath;

  // Already running inside the deploy worktree: nothing to set up.
  if (await _samePath(topLevel, dir)) {
    final head = (await git.run(['rev-parse', 'HEAD'])).trim();
    return DeployCheckout(root: root, commit: head, worktree: true, mainRepo: mainRepo);
  }

  if (!create) {
    if (!Directory(dir).existsSync()) {
      throw DeployCheckoutException(
        'No deploy worktree at $dir. Run `build` first, or `release`, or '
        'pass --in-place to deploy the current directory.',
      );
    }
    final wt = gitIn(dir);
    final head = (await wt.run(['rev-parse', 'HEAD'])).trim();
    return DeployCheckout(
      root: p.normalize(p.join(dir, subPath)),
      commit: head,
      worktree: true,
      mainRepo: mainRepo,
      worktreeDir: dir,
    );
  }

  final warnings = <String>[];
  String target;
  if (ref == null) {
    final branch = (await git.run(['branch', '--show-current'])).trim();
    if (isGitButlerWorkspace(branch)) {
      throw DeployCheckoutException(
        'HEAD is the GitButler workspace ($branch), a merge of every applied '
        'branch, so it is not a commit to deploy.\n'
        'Pass the commit or branch to deploy: --commit <hash|branch>. '
        'A branch tip includes the branches it is stacked on, and nothing '
        'from unrelated applied branches.',
      );
    }
    target = 'HEAD';
    final status = (await git.run(['status', '--porcelain'])).trim();
    if (status.isNotEmpty) {
      warnings.add(
        'Uncommitted changes are not part of this deploy: only '
        'commits are. Commit them first, or pass --in-place.',
      );
    }
  } else {
    target = ref;
  }

  final String commit;
  try {
    commit = (await git.run(['rev-parse', '--verify', '$target^{commit}'])).trim();
  } on GitException {
    throw DeployCheckoutException('"$target" is not a commit in this repository.');
  }

  // Always a fresh worktree: drop one left over from an earlier run.
  if (await _isRegisteredWorktree(git, dir)) {
    await removeDeployCheckout(git: git, dir: dir);
  }
  if (FileSystemEntity.typeSync(dir) != FileSystemEntityType.notFound) {
    throw DeployCheckoutException(
      '$dir exists but is not a git worktree of this repository. Move it '
      'away or choose another folder with --worktree-dir.',
    );
  }
  Directory(p.dirname(dir)).createSync(recursive: true);
  await git.run(['worktree', 'add', '--detach', dir, commit]);

  return DeployCheckout(
    root: p.normalize(p.join(dir, subPath)),
    commit: commit,
    worktree: true,
    mainRepo: mainRepo,
    worktreeDir: dir,
    warnings: warnings,
  );
}

/// Removes the deploy worktree at [dir], with everything in it (ignored files
/// too), and forgets it in git. [git] runs in the main checkout.
Future<void> removeDeployCheckout({required GitClient git, required String dir}) async {
  if (await _isRegisteredWorktree(git, dir)) {
    await git.run(['worktree', 'remove', '--force', dir]);
  }
  await git.run(['worktree', 'prune']);
}

Future<bool> _isRegisteredWorktree(GitClient git, String dir) async {
  final listing = await git.run(['worktree', 'list', '--porcelain']);
  for (final line in listing.split('\n')) {
    if (!line.startsWith('worktree ')) continue;
    if (await _samePath(line.substring('worktree '.length).trim(), dir)) {
      return true;
    }
  }
  return false;
}

Future<bool> _samePath(String a, String b) async => await _realPath(a) == await _realPath(b);

/// Resolves symlinks when the path exists (macOS `/var` vs `/private/var`).
Future<String> _realPath(String path) async {
  try {
    return await Directory(path).resolveSymbolicLinks();
  } on FileSystemException {
    return p.normalize(path);
  }
}

/// Where a project's age key was found, and what was searched.
class AgeKeyResolution {
  const AgeKeyResolution({this.keyFile, this.provided = false, this.searched = const []});

  /// File to export as `SOPS_AGE_KEY_FILE`, when one was located.
  final String? keyFile;

  /// The key is already available to the decrypt script (an `age-key.txt` in
  /// the checkout, or `SOPS_AGE_KEY` / `SOPS_AGE_KEY_FILE` in the environment).
  final bool provided;

  /// Locations looked at, for the message when nothing was found.
  final List<String> searched;

  bool get found => provided || keyFile != null;
}

/// Finds the age key for one project, so a deploy worktree (which only has
/// committed files) can still decrypt the secrets.
///
/// Every project has its own key, so the shared fallback is named after the
/// project: `~/.config/anyhoo/<project>-age-key.txt`. Order:
///
/// 1. `age-key.txt` in the checkout (the decrypt script reads this itself)
/// 2. `SOPS_AGE_KEY` or `SOPS_AGE_KEY_FILE` in the environment
/// 3. `secrets.age_key_file` from the deploy config (`~` and paths relative to
///    the main checkout work)
/// 4. `age-key.txt` in the main checkout (git-ignored, never committed)
/// 5. `~/.config/anyhoo/<project>-age-key.txt`
///
/// [project] is the main checkout's folder name, the same from any worktree.
AgeKeyResolution resolveAgeKey({
  required String root,
  required String mainRepo,
  required String project,
  required Map<String, String> environment,
  String? configured,
  String? home,
}) {
  final searched = <String>[];
  if (File(p.join(root, 'age-key.txt')).existsSync()) {
    return const AgeKeyResolution(provided: true);
  }
  searched.add(p.join(root, 'age-key.txt'));

  final key = environment['SOPS_AGE_KEY'];
  final keyFile = environment['SOPS_AGE_KEY_FILE'];
  if ((key != null && key.isNotEmpty) || (keyFile != null && keyFile.isNotEmpty)) {
    return const AgeKeyResolution(provided: true);
  }
  searched.add(r'$SOPS_AGE_KEY or $SOPS_AGE_KEY_FILE');

  final candidates = <String>[];
  if (configured != null && configured.isNotEmpty) {
    candidates.add(_expand(configured, mainRepo, home));
  }
  candidates.add(p.join(mainRepo, 'age-key.txt'));
  if (home != null) {
    candidates.add(p.join(home, '.config', 'anyhoo', '$project-age-key.txt'));
  }
  for (final c in candidates) {
    if (File(c).existsSync()) {
      return AgeKeyResolution(keyFile: c, searched: searched);
    }
    searched.add(c);
  }
  return AgeKeyResolution(searched: searched);
}

String _expand(String path, String mainRepo, String? home) {
  if (path == '~' || path.startsWith('~/')) {
    return p.join(home ?? '', path.length > 2 ? path.substring(2) : '');
  }
  return p.isAbsolute(path) ? path : p.join(mainRepo, path);
}
