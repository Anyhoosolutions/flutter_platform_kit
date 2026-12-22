import 'package:anyhoo_design_system/anyhoo_design_system.dart';
import 'package:anyhoo_remote_config/anyhoo_remote_config.dart';
import 'package:anyhoo_settings/anyhoo_settings.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

class _Config implements AnyhooRemoteConfigValues<_Config> {
  const _Config([this.values = const {}]);

  final Map<String, String> values;

  @override
  _Config withMap(Map<String, dynamic> map) => _Config(map.map((key, value) => MapEntry(key, value.toString())));

  @override
  Map<String, dynamic> toMap() => values;
}

final _strings = RemoteConfigDebugStrings(
  title: 'Remote Config',
  empty: 'No values yet.',
  changed: 'Changed',
  updated: (time) => 'Updated $time',
  copied: 'Copied',
);

Future<RemoteConfigCubit<_Config>> _pump(
  WidgetTester tester,
  Map<String, String> values, {
  Map<String, Object> defaults = const {},
  Widget? footer,
}) async {
  final service = FakeAnyhooRemoteConfigService(values: values);
  final cubit = RemoteConfigCubit<_Config>(service: service, initialValues: const _Config());
  addTearDown(cubit.close);
  await tester.pumpWidget(
    MaterialApp(
      theme: AnyhooTheme.light(),
      home: Scaffold(
        body: SingleChildScrollView(
          child: BlocProvider.value(
            value: cubit,
            child: RemoteConfigDebugSection<_Config>(strings: _strings, defaults: defaults, footer: footer),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump();
  return cubit;
}

void main() {
  testWidgets('lists every key and value, sorted by key', (tester) async {
    await _pump(tester, {'b_flag': 'true', 'a_message': 'hello'});

    expect(find.text('a_message'), findsOneWidget);
    expect(find.text('hello'), findsOneWidget);
    expect(find.text('b_flag'), findsOneWidget);
    expect(tester.getTopLeft(find.text('a_message')).dy, lessThan(tester.getTopLeft(find.text('b_flag')).dy));
    expect(find.textContaining('Updated'), findsOneWidget);
  });

  testWidgets('marks only values that differ from a known default', (tester) async {
    await _pump(
      tester,
      {'on_default': 'true', 'overridden': 'false', 'no_default': 'x'},
      defaults: {'on_default': true, 'overridden': true},
    );

    expect(find.text('Changed'), findsOneWidget);
    expect(
      find.descendant(of: find.byKey(const Key('remote-config-overridden')), matching: find.text('Changed')),
      findsOneWidget,
    );
  });

  testWidgets('says so when there are no values, and shows the footer', (tester) async {
    await _pump(tester, {}, footer: const Text('How to change a value'));

    expect(find.text('No values yet.'), findsOneWidget);
    expect(find.text('How to change a value'), findsOneWidget);
  });

  testWidgets('follows live updates', (tester) async {
    final service = FakeAnyhooRemoteConfigService(values: const {'message': 'before'});
    final cubit = RemoteConfigCubit<_Config>(service: service, initialValues: const _Config());
    addTearDown(cubit.close);
    await tester.pumpWidget(
      MaterialApp(
        theme: AnyhooTheme.light(),
        home: Scaffold(
          body: BlocProvider.value(
            value: cubit,
            child: RemoteConfigDebugSection<_Config>(strings: _strings),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    expect(find.text('before'), findsOneWidget);

    service.update(const {'message': 'after'});
    await tester.pump();
    await tester.pump();

    expect(find.text('after'), findsOneWidget);
    expect(find.text('before'), findsNothing);
  });
}
