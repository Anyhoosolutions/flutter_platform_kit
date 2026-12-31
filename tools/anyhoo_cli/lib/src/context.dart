import 'dart:io';

/// An error to show the user as it is, without a stack trace.
class CliException implements Exception {
  CliException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Everything the commands need from the outside world, so tests can fake it.
class Context {
  Context({
    required this.directory,
    required this.environment,
    required this.out,
    required this.err,
    required this.processes,
    required this.operatingSystem,
    required this.tempDirectory,
  });

  factory Context.system() => Context(
    directory: Directory.current.path,
    environment: Platform.environment,
    out: stdout,
    err: stderr,
    processes: const SystemProcesses(),
    operatingSystem: Platform.operatingSystem,
    tempDirectory: Directory.systemTemp.path,
  );

  /// The same outside world, seen from another directory.
  Context at(String other) => Context(
    directory: other,
    environment: environment,
    out: out,
    err: err,
    processes: processes,
    operatingSystem: operatingSystem,
    tempDirectory: tempDirectory,
  );

  /// Where the command was run from.
  final String directory;
  final Map<String, String> environment;
  final StringSink out;
  final StringSink err;
  final Processes processes;

  /// `macos`, `linux` or `windows`.
  final String operatingSystem;
  final String tempDirectory;
}

abstract class Processes {
  /// Runs a command attached to the terminal and returns its exit code.
  Future<int> run(String executable, List<String> args, {String? workingDirectory, Map<String, String>? environment});

  /// Runs a command and captures its output. A missing executable gives exit
  /// code 127 instead of throwing.
  Future<ProcessResult> capture(
    String executable,
    List<String> args, {
    String? workingDirectory,
    Map<String, String>? environment,
  });

  /// Sends SIGINT to [pid]; false when there is no such process.
  bool interrupt(int pid);

  /// Whether something accepts connections on [port] on this machine.
  Future<bool> isListening(int port);

  /// This machine's address on the local network.
  Future<String?> lanAddress();
}

class SystemProcesses implements Processes {
  const SystemProcesses();

  @override
  Future<int> run(
    String executable,
    List<String> args, {
    String? workingDirectory,
    Map<String, String>? environment,
  }) async {
    // Ctrl-C reaches the child too. Ignore it here so the child can shut down
    // cleanly (the emulators export their data then) before we exit.
    final interrupts = ProcessSignal.sigint.watch().listen((_) {});
    try {
      final process = await Process.start(
        executable,
        args,
        workingDirectory: workingDirectory,
        environment: environment,
        mode: ProcessStartMode.inheritStdio,
        runInShell: Platform.isWindows,
      );
      return await process.exitCode;
    } on ProcessException catch (e) {
      throw CliException('Could not run $executable: ${e.message}');
    } finally {
      await interrupts.cancel();
    }
  }

  @override
  Future<ProcessResult> capture(
    String executable,
    List<String> args, {
    String? workingDirectory,
    Map<String, String>? environment,
  }) async {
    try {
      return await Process.run(
        executable,
        args,
        workingDirectory: workingDirectory,
        environment: environment,
        runInShell: Platform.isWindows,
      );
    } on ProcessException catch (e) {
      return ProcessResult(0, 127, '', e.message);
    }
  }

  @override
  bool interrupt(int pid) => Process.killPid(pid, ProcessSignal.sigint);

  @override
  Future<String?> lanAddress() async {
    final interfaces = await NetworkInterface.list(type: InternetAddressType.IPv4);
    // Wi-Fi and Ethernet first, so a VPN does not win.
    final physical = RegExp(r'^(en|eth|wl)');
    interfaces.sort((a, b) => (physical.hasMatch(a.name) ? 0 : 1) - (physical.hasMatch(b.name) ? 0 : 1));
    for (final interface in interfaces) {
      for (final address in interface.addresses) {
        if (!address.isLoopback && !address.isLinkLocal) return address.address;
      }
    }
    return null;
  }

  @override
  Future<bool> isListening(int port) async {
    try {
      final socket = await Socket.connect('127.0.0.1', port, timeout: const Duration(seconds: 1));
      socket.destroy();
      return true;
    } on SocketException {
      return false;
    }
  }
}
