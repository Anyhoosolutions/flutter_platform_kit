import 'package:args/command_runner.dart';

import '../context.dart';
import '../project.dart';

class DoctorCommand extends Command<int> {
  DoctorCommand(this._context);

  final Context _context;

  @override
  String get name => 'doctor';

  @override
  String get description => 'Check that this machine has what the project needs.';

  @override
  Future<int> run() async {
    var failures = 0;
    void line(bool ok, String text, {bool required = true}) {
      if (!ok && required) failures++;
      _context.out.writeln('${ok ? 'ok  ' : (required ? 'FAIL' : 'warn')}  $text');
    }

    Project? project;
    try {
      project = Project.load(_context.directory);
      line(true, 'project.yaml in ${project.root}');
    } on CliException catch (e) {
      line(false, e.message);
    }

    Future<bool> has(String executable, List<String> args) async =>
        (await _context.processes.capture(executable, args)).exitCode == 0;

    line(await has('git', ['--version']), 'git');
    line(await has('flutter', ['--version']), 'flutter');
    line(await has('firebase', ['--version']), 'firebase (npm i -g firebase-tools)');
    line(await has('kanbn', ['version']), 'kanbn (without it, `kanban move` uses npx)', required: false);

    final java = project?.emulator?.javaVersion;
    if (java != null) {
      final found = _context.operatingSystem == 'macos'
          ? await has('/usr/libexec/java_home', ['-v', java])
          : await has('java', ['-version']);
      line(found, _context.operatingSystem == 'macos' ? 'Java $java' : 'java (version $java not checked here)');
    }

    if (project != null && project.emulator != null) {
      final busy = [
        for (final entry in project.ports.entries)
          if (await _context.processes.isListening(entry.value)) '${entry.key} ${entry.value}',
      ];
      line(
        busy.isEmpty,
        busy.isEmpty ? 'emulator ports are free' : 'ports in use: ${busy.join(', ')}',
        required: false,
      );
    }
    return failures == 0 ? 0 : 1;
  }
}
