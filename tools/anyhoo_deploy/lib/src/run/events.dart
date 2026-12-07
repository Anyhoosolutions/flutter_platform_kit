import 'dart:convert';
import 'dart:io';

enum DeployEventType { planned, stepStarted, log, stepFinished, finished }

/// Progress of a run, one event at a time. The GUI renders the JSON form; the
/// terminal gets the text form.
class DeployEvent {
  const DeployEvent(this.type,
      {this.stepId, this.title, this.message, this.status, this.data});

  final DeployEventType type;
  final String? stepId;
  final String? title;
  final String? message;

  /// For `stepFinished` / `finished`: `success`, `failed` or `skipped`.
  final String? status;
  final Map<String, Object?>? data;

  Map<String, Object?> toJson() => {
        'event': type.name,
        if (stepId != null) 'step': stepId,
        if (title != null) 'title': title,
        if (message != null) 'message': message,
        if (status != null) 'status': status,
        if (data != null) 'data': data,
      };
}

typedef EventSink = void Function(DeployEvent event);

/// One JSON object per line on stdout.
EventSink jsonReporter([StringSink? out]) {
  final sink = out ?? stdout;
  return (e) => sink.writeln(jsonEncode(e.toJson()));
}

/// Readable output for a terminal.
EventSink textReporter([StringSink? out]) {
  final sink = out ?? stdout;
  return (e) {
    switch (e.type) {
      case DeployEventType.planned:
        sink.writeln(e.message ?? '');
      case DeployEventType.stepStarted:
        sink.writeln('\n▶ ${e.title}');
      case DeployEventType.log:
        sink.writeln('  ${e.message}');
      case DeployEventType.stepFinished:
        final mark = switch (e.status) {
          'success' => '✓',
          'skipped' => '–',
          _ => '✗',
        };
        sink.writeln(
            '$mark ${e.title}${e.message == null ? '' : ': ${e.message}'}');
      case DeployEventType.finished:
        sink.writeln('\n${e.status == 'success' ? 'Done.' : 'Failed.'}'
            '${e.message == null ? '' : ' ${e.message}'}');
    }
  };
}
