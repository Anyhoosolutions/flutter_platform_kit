import 'package:anyhoo_telemetry/anyhoo_telemetry.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeReporter implements CrashReporter {
  final flutterErrors = <FlutterErrorDetails>[];
  final errors = <Object>[];

  @override
  void recordFlutterError(FlutterErrorDetails details) => flutterErrors.add(details);

  @override
  void recordError(Object error, StackTrace stackTrace) => errors.add(error);
}

void main() {
  late FlutterExceptionHandler? originalFlutterHandler;
  late bool Function(Object, StackTrace)? originalPlatformHandler;

  setUp(() {
    originalFlutterHandler = FlutterError.onError;
    originalPlatformHandler = PlatformDispatcher.instance.onError;
  });

  tearDown(() {
    FlutterError.onError = originalFlutterHandler;
    PlatformDispatcher.instance.onError = originalPlatformHandler;
  });

  test('reports Flutter errors and still calls the earlier handler (Sentry)', () {
    final sentryReceived = <FlutterErrorDetails>[];
    FlutterError.onError = sentryReceived.add;
    final reporter = _FakeReporter();
    chainCrashReporter(reporter);
    final details = FlutterErrorDetails(exception: Exception('boom'));

    FlutterError.onError!(details);

    expect(reporter.flutterErrors, [details]);
    expect(sentryReceived, [details]);
  });

  test('reports platform errors and returns what the earlier handler said', () {
    final sentryReceived = <Object>[];
    PlatformDispatcher.instance.onError = (error, stack) {
      sentryReceived.add(error);
      return false;
    };
    final reporter = _FakeReporter();
    chainCrashReporter(reporter);

    final handled = PlatformDispatcher.instance.onError!('bad', StackTrace.empty);

    expect(reporter.errors, ['bad']);
    expect(sentryReceived, ['bad']);
    expect(handled, isFalse);
  });

  test('counts a platform error as handled when nothing was installed before', () {
    PlatformDispatcher.instance.onError = null;
    final reporter = _FakeReporter();
    chainCrashReporter(reporter);

    expect(PlatformDispatcher.instance.onError!('bad', StackTrace.empty), isTrue);
    expect(reporter.errors, ['bad']);
  });

  test('the returned function puts the earlier handlers back', () {
    void earlierFlutter(FlutterErrorDetails details) {}
    bool earlierPlatform(Object error, StackTrace stack) => true;
    FlutterError.onError = earlierFlutter;
    PlatformDispatcher.instance.onError = earlierPlatform;

    final restore = chainCrashReporter(_FakeReporter());
    expect(FlutterError.onError, isNot(same(earlierFlutter)));
    restore();

    expect(FlutterError.onError, same(earlierFlutter));
    expect(PlatformDispatcher.instance.onError, same(earlierPlatform));
  });
}
