import 'package:args/command_runner.dart';

import 'commands/doctor_command.dart';
import 'commands/emulator_command.dart';
import 'commands/goldens_command.dart';
import 'commands/kanban_command.dart';
import 'commands/open_command.dart';
import 'context.dart';

/// Runs `anyhoo <args>` and returns the exit code.
Future<int> runAnyhoo(List<String> args, Context context) async {
  final runner = CommandRunner<int>('anyhoo', 'Everyday tasks for Anyhoo projects.')
    ..addCommand(EmulatorCommand(context))
    ..addCommand(GoldensCommand(context))
    ..addCommand(OpenCommand(context))
    ..addCommand(DoctorCommand(context))
    ..addCommand(KanbanCommand(context));
  try {
    return await runner.run(args) ?? 0;
  } on UsageException catch (e) {
    context.err.writeln(e);
    return 64;
  } on CliException catch (e) {
    context.err.writeln(e.message);
    return 1;
  }
}
