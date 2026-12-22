import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:path/path.dart' as p;

import '../git/git_client.dart';
import '../plan/plan.dart';
import '../release/release_notes.dart';
import '../release/tag_trigger.dart';
import '../version/tool_version.dart';
import '../version/version_defines.dart';
import 'deploy_record.dart';
import 'events.dart';
import 'process_runner.dart';
import 'remote_config_drift.dart';

/// A step failed; the message says why.
class StepFailure implements Exception {
  StepFailure(this.message);
  final String message;
  @override
  String toString() => message;
}

class ExecutionResult {
  const ExecutionResult({
    required this.success,
    this.failedStep,
    this.error,
    this.artifact,
    this.artifactSha256,
    this.record,
  });

  final bool success;
  final String? failedStep;
  final String? error;

  /// Absolute path of the built artifact, if a build step produced one.
  final String? artifact;
  final String? artifactSha256;
  final DeployRecord? record;
}

final RegExp _hostingUrl = RegExp(r'Hosting URL:\s*(\S+)');

/// Android App Distribution notes are capped; stay well under the limit.
const int releaseNotesMaxChars = 4000;

/// Runs the steps of a [DeployPlan].
///
/// Steps run in order. After a failure only steps marked `runsOnFailure` still
/// run (to record the failed deploy); the rest are reported as skipped.
class Executor {
  Executor({
    required this.root,
    required this.git,
    required this.runner,
    required this.emit,
    this.processEnvironment = const {},
    this.extraEnvironment = const {},
    this.decryptScript,
    this.notesOverride,
    this.force = false,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final String root;
  final GitClient git;
  final ProcessRunner runner;
  final EventSink emit;

  /// The process environment (used for GITHUB_STEP_SUMMARY).
  final Map<String, String> processEnvironment;

  /// Added to every step's environment (e.g. `SOPS_AGE_KEY_FILE`).
  final Map<String, String> extraEnvironment;

  /// Absolute path of the kit's decrypt script (for [decryptScriptToken]).
  final String? decryptScript;

  /// Replaces generated release notes when set.
  final String? notesOverride;

  /// Go ahead even when Remote Config was changed in the console.
  final bool force;
  final DateTime Function() _clock;

  Future<ExecutionResult> run(
    DeployPlan plan,
    List<PlanStep> steps, {
    String? artifact,
    String? artifactSha256,
    bool emitFinished = true,
  }) async {
    final state = _State(startedAt: _clock())
      ..artifact = artifact
      ..artifactSha256 = artifactSha256;

    for (final step in steps) {
      if (state.failedStep != null && !step.runsOnFailure) {
        emit(DeployEvent(DeployEventType.stepFinished,
            stepId: step.id, title: step.title, status: 'skipped'));
        continue;
      }
      emit(DeployEvent(DeployEventType.stepStarted,
          stepId: step.id, title: step.title));
      try {
        await _runStep(step, plan, state);
        emit(DeployEvent(DeployEventType.stepFinished,
            stepId: step.id, title: step.title, status: 'success'));
      } on StepFailure catch (e) {
        emit(DeployEvent(DeployEventType.stepFinished,
            stepId: step.id,
            title: step.title,
            status: 'failed',
            message: e.message));
        state.failedStep ??= step.id;
        state.error ??= e.message;
      }
    }

    final ok = state.failedStep == null;
    if (emitFinished) {
      emit(DeployEvent(DeployEventType.finished,
          status: ok ? 'success' : 'failed',
          message: ok ? null : '${state.failedStep}: ${state.error}'));
    }
    return ExecutionResult(
      success: ok,
      failedStep: state.failedStep,
      error: state.error,
      artifact: state.artifact,
      artifactSha256: state.artifactSha256,
      record: state.record,
    );
  }

  void _log(String line) =>
      emit(DeployEvent(DeployEventType.log, message: line));

  Future<void> _runStep(PlanStep step, DeployPlan plan, _State state) async {
    if (step.internal != null) {
      return _internal(step, plan, state);
    }
    final command = [for (final a in step.command!) _substitute(a, state)];
    if (command.any((a) => a.contains('<build number>'))) {
      throw StepFailure('The build number is not resolved yet.');
    }
    final cwd = p.join(root, step.workingDirectory);
    final code = await runner.run(
      command,
      workingDirectory: cwd,
      environment: _environmentFor(step),
      onLine: (line) {
        _log(line);
        final m = _hostingUrl.firstMatch(line);
        if (m != null) state.url = m[1];
      },
    );
    if (code != 0) throw StepFailure('exit code $code');
    if (step.produces != null) {
      state.artifact = _findArtifact(cwd, step.produces!);
      if (File(state.artifact!).existsSync()) {
        state.artifactSha256 = await sha256OfFile(state.artifact!);
      }
      _log('Built ${state.artifact}');
    }
  }

  Map<String, String> _environmentFor(PlanStep step) => {
        ...extraEnvironment,
        for (final e in step.environment.entries)
          // Relative to the repo root in the plan; commands run elsewhere.
          e.key: e.key == 'GOOGLE_APPLICATION_CREDENTIALS'
              ? p.join(root, e.value)
              : e.value,
      };

  String _substitute(String arg, _State state) {
    if (arg == artifactToken) {
      return state.artifact ??
          (throw StepFailure('No artifact: run the build first.'));
    }
    if (arg == decryptScriptToken) {
      return decryptScript ??
          (throw StepFailure('Cannot find the sops_secrets decrypt script. '
              'Install anyhoo_deploy from the flutter_platform_kit repo, or '
              'set ANYHOO_SOPS_DECRYPT to its path.'));
    }
    return arg;
  }

  String _findArtifact(String cwd, String produces) {
    final full = p.join(cwd, produces);
    final base = p.basename(full);
    if (!base.contains('*')) {
      if (FileSystemEntity.typeSync(full) == FileSystemEntityType.notFound) {
        throw StepFailure('Build finished but $full does not exist.');
      }
      return full;
    }
    final pattern =
        RegExp('^${base.split('*').map(RegExp.escape).join('.*')}\$');
    final dir = Directory(p.dirname(full));
    final matches = dir.existsSync()
        ? (dir
            .listSync()
            .where((e) => pattern.hasMatch(p.basename(e.path)))
            .map((e) => e.path)
            .toList()
          ..sort())
        : <String>[];
    if (matches.isEmpty) {
      throw StepFailure('Build finished but nothing matches $full.');
    }
    return matches.first;
  }

  // ---- internal steps

  Future<void> _internal(PlanStep step, DeployPlan plan, _State state) async {
    switch (step.internal) {
      case InternalAction.resolveVersion:
        _log('Version ${plan.request.versionLabel}');
        final w = plan.request.buildNumber?.warning;
        if (w != null) {
          state.warnings.add(w);
          _log('Warning: $w');
        }
      case InternalAction.releaseNotes:
        await _writeReleaseNotes(plan, state);
      case InternalAction.firebaseConfig:
        _writeFirebaseConfig(step.data);
      case InternalAction.remoteConfigDrift:
        await _checkRemoteConfigDrift(step, plan, state);
      case InternalAction.record:
        await _writeRecord(plan, state);
      case InternalAction.stampFile:
        _writeStampFile(step);
      case InternalAction.githubDeployment:
        await _recordGithubDeployment(plan, state);
      default:
        throw StepFailure('Unknown internal step ${step.internal}');
    }
  }

  Future<void> _writeReleaseNotes(DeployPlan plan, _State state) async {
    final r = plan.request;
    String text;
    if (notesOverride != null && notesOverride!.trim().isNotEmpty) {
      text = notesOverride!.trim();
    } else {
      final notes = await generateReleaseNotes(git,
          target: r.target, flavor: r.flavor.name, ref: r.git.commit);
      text = notes.toMarkdown(maxChars: releaseNotesMaxChars);
      _log(notes.sinceTag == null
          ? 'No earlier ${r.target.name}/${r.flavor.name} deploy; using the latest commits.'
          : 'Changes since ${notes.sinceTag}.');
    }
    final file = File(p.join(root, releaseNotesPath));
    file.parent.createSync(recursive: true);
    file.writeAsStringSync('$text\n');
    state.notes = text;
  }

  void _writeFirebaseConfig(Map<String, Object?> data) {
    final out = File(p.join(root, data['path']! as String));
    final Map<String, Object?> content;
    if (data['kind'] == 'hosting') {
      final target = data['target']! as String;
      final source = File(p.join(root, 'firebase.json'));
      if (!source.existsSync()) {
        throw StepFailure('firebase.json not found in $root');
      }
      final Object? json;
      try {
        json = jsonDecode(source.readAsStringSync());
      } on FormatException catch (e) {
        throw StepFailure('firebase.json is not valid JSON: ${e.message}');
      }
      final hosting = json is Map ? json['hosting'] : null;
      final entries = [
        if (hosting is List) ...hosting else if (hosting is Map) hosting,
      ].whereType<Map<Object?, Object?>>().where((e) =>
          e['target'] == target || (hosting is Map && e['target'] == null));
      if (entries.isEmpty) {
        throw StepFailure('firebase.json has no hosting target "$target".');
      }
      content = {'hosting': entries.toList()};
    } else {
      final template = data['template']! as String;
      if (!File(p.join(root, template)).existsSync()) {
        throw StepFailure('Remote Config template $template not found.');
      }
      content = {
        'remoteconfig': {'template': template},
      };
    }
    out.writeAsStringSync(
        '${const JsonEncoder.withIndent('  ').convert(content)}\n');
    _log('Wrote ${data['path']}');
  }

  Future<void> _checkRemoteConfigDrift(
      PlanStep step, DeployPlan plan, _State state) async {
    final r = plan.request;
    final template = step.data['template']! as String;
    final tags = (await git.run([
      'tag',
      '--list',
      recordTagPattern(r.target, r.flavor.name),
      '--sort=-creatordate',
    ]))
        .trim();
    if (tags.isEmpty) {
      _log('No earlier Remote Config deploy; nothing to compare the live '
          'template with.');
      return;
    }
    final baselineTag = tags.split('\n').first.trim();
    Map<String, Object?> baseline;
    try {
      baseline = jsonDecode(await git.run(['show', '$baselineTag:$template']))
          as Map<String, Object?>;
    } catch (e) {
      throw StepFailure('Cannot read $template as of $baselineTag: $e');
    }

    final livePath = p.join(root, '.anyhoo/build/remoteconfig.live.json');
    File(livePath).parent.createSync(recursive: true);
    final code = await runner.run(
      [
        'firebase',
        'remoteconfig:get',
        '--project',
        '${step.data['project']}',
        '--output',
        livePath
      ],
      workingDirectory: root,
      environment: _environmentFor(step),
      onLine: _log,
    );
    if (code != 0) {
      final msg =
          'Could not read the live Remote Config template (exit $code).';
      if (!force) throw StepFailure('$msg Use --force to publish anyway.');
      state.warnings.add(msg);
      return;
    }
    final live =
        jsonDecode(File(livePath).readAsStringSync()) as Map<String, Object?>;
    final drift = remoteConfigDrift(live, baseline);
    if (drift.isEmpty) {
      _log('Live template matches $baselineTag.');
      return;
    }
    final text = drift.map((d) => '  - $d').join('\n');
    if (!force) {
      throw StepFailure('The live Remote Config differs from the last deploy '
          '($baselineTag); publishing would overwrite:\n$text\n'
          'Pull those changes into $template first, or use --force.');
    }
    state.warnings.add('Overwrote console changes: ${drift.join('; ')}');
    _log('--force: overwriting console changes:\n$text');
  }

  Future<void> _writeRecord(DeployPlan plan, _State state) async {
    final r = plan.request;
    final record = DeployRecord(
      target: r.target.name,
      flavor: r.flavor.name,
      firebaseProjectId: r.flavor.firebaseProjectId,
      versionLabel: r.versionLabel,
      versionName: r.version.name,
      buildNumber: r.buildNumber?.value,
      commit: r.git.commit,
      branch: r.git.branch,
      dirty: r.git.dirty,
      buildSource: r.environment.source,
      ciRunId: r.environment.runId,
      ciRunUrl: r.environment.runUrl,
      startedAt: state.startedAt,
      finishedAt: _clock(),
      status: state.failedStep == null ? 'success' : 'failed',
      failedStep: state.failedStep,
      error: state.error,
      toolVersion: anyhooDeployVersion,
      tag: r.recordTag,
      artifactSha256: state.artifactSha256,
      releaseNotes: state.notes,
      url: state.url,
      warnings: state.warnings,
    );
    final file = File(p.join(root, recordPath));
    file.parent.createSync(recursive: true);
    file.writeAsStringSync('${record.encode()}\n');
    state.record = record;
    _log('Wrote $recordPath');

    final summary = processEnvironment['GITHUB_STEP_SUMMARY'];
    if (summary != null && summary.isNotEmpty) {
      File(summary).writeAsStringSync('${record.toSummaryMarkdown()}\n',
          mode: FileMode.append);
    }
  }
}

extension on Executor {
  void _writeStampFile(PlanStep step) {
    final path = step.data['path'] as String;
    final values = (step.data['values'] as Map).cast<String, String>();
    final file = File(p.join(root, path));
    file.parent.createSync(recursive: true);
    file.writeAsStringSync(renderStampFile(values));
    _log('Stamped $path');
  }

  /// `owner/name` of the GitHub repository, from the CI environment or the
  /// `origin` remote.
  Future<String?> _githubRepo() async {
    final fromEnv = processEnvironment['GITHUB_REPOSITORY'];
    if (fromEnv != null && fromEnv.contains('/')) return fromEnv;
    try {
      final url = (await git.run(['remote', 'get-url', 'origin'])).trim();
      final m = RegExp(r'github\.com[:/]([^/]+)/([^/]+?)(?:\.git)?/?$')
          .firstMatch(url);
      return m == null ? null : '${m[1]}/${m[2]}';
    } catch (_) {
      return null;
    }
  }

  /// Creates a GitHub Deployment for this deploy and sets its status. Never
  /// fails the deploy: the record tag and `record.json` already exist, so a
  /// problem here (no `gh`, no token, no permission) is only a warning.
  Future<void> _recordGithubDeployment(DeployPlan plan, _State state) async {
    final record = state.record;
    if (record == null) {
      _log('No deploy record to publish; skipping the GitHub Deployment.');
      return;
    }
    void skip(String why) {
      final msg = 'GitHub Deployment not recorded: $why';
      state.warnings.add(msg);
      _log('Warning: $msg');
    }

    final repo = await _githubRepo();
    if (repo == null) return skip('could not tell the GitHub repository.');

    final r = plan.request;
    final env = githubEnvironmentName(r.target, r.flavor.name);
    final scratch = Directory(p.join(root, p.dirname(githubDeploymentPath)))
      ..createSync(recursive: true);

    String shortDescription(String text) =>
        text.length <= 140 ? text : '${text.substring(0, 137)}...';

    File(p.join(root, githubDeploymentPath)).writeAsStringSync(jsonEncode({
      'ref': record.commit,
      'task': 'deploy',
      'environment': env,
      'auto_merge': false,
      'required_contexts': <String>[],
      'transient_environment': false,
      'production_environment': r.flavor.name == 'prod',
      'description': shortDescription(
          'Deploy ${record.target}/${record.flavor} ${record.versionLabel}'),
      'payload': {
        'target': record.target,
        'flavor': record.flavor,
        'version': record.versionLabel,
        'tag': record.tag,
        'tool': record.toolVersion,
        'source': record.buildSource,
        'status': record.status,
      },
    }));

    String? deploymentId;
    final created = await runner.run(
      [
        'gh',
        'api',
        '-X',
        'POST',
        'repos/$repo/deployments',
        '--input',
        githubDeploymentPath,
        '--jq',
        '.id',
      ],
      workingDirectory: root,
      onLine: (line) {
        if (RegExp(r'^\d+$').hasMatch(line.trim())) {
          deploymentId = line.trim();
        } else {
          _log(line);
        }
      },
    );
    if (created != 0 || deploymentId == null) {
      return skip('creating the deployment failed (exit code $created). Needs '
          'the gh CLI, a token with deployments:write, and the commit '
          '${record.commit.substring(0, 7)} pushed to GitHub.');
    }

    File(p.join(scratch.path, p.basename(githubDeploymentStatusPath)))
        .writeAsStringSync(jsonEncode({
      'state': record.success ? 'success' : 'failure',
      'description': shortDescription(record.success
          ? 'Deployed ${record.versionLabel}'
          : 'Failed at ${record.failedStep}: ${record.error}'),
      if (record.success && record.url != null) 'environment_url': record.url,
      if (record.ciRunUrl != null) 'log_url': record.ciRunUrl,
      'auto_inactive': true,
    }));
    final status = await runner.run(
      [
        'gh',
        'api',
        '-X',
        'POST',
        'repos/$repo/deployments/$deploymentId/statuses',
        '--input',
        githubDeploymentStatusPath,
        '--silent',
      ],
      workingDirectory: root,
      onLine: _log,
    );
    if (status != 0) {
      return skip('deployment $deploymentId was created but setting its '
          'status failed (exit code $status).');
    }
    _log('Recorded GitHub Deployment $deploymentId ($env).');
  }
}

class _State {
  _State({required this.startedAt});
  final DateTime startedAt;
  String? artifact;
  String? artifactSha256;
  String? notes;
  String? url;
  final List<String> warnings = [];
  String? failedStep;
  String? error;
  DeployRecord? record;
}

Future<String> sha256OfFile(String path) async =>
    (await sha256.bind(File(path).openRead()).first).toString();

/// Synchronous variant for pre-flight checks.
String sha256OfFileSync(String path) =>
    sha256.convert(File(path).readAsBytesSync()).toString();
