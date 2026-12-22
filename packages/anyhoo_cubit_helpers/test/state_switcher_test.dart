import 'package:anyhoo_cubit_helpers/anyhoo_cubit_helpers.dart';
import 'package:anyhoo_design_system/anyhoo_design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

class _State extends LoadableState<List<String>> {
  const _State({super.data, super.errorMessage, super.isLoading});
}

class _Cubit extends Cubit<_State> {
  _Cubit(super.initial);
}

Future<void> _pump(WidgetTester tester, _State state) {
  return tester.pumpWidget(
    MaterialApp(
      theme: AnyhooTheme.light(),
      home: BlocProvider(
        create: (_) => _Cubit(state),
        child: StateSwitcher<_Cubit, _State, List<String>>(
          skeleton: const Text('skeleton'),
          emptyBuilder: (_, _) => const Text('empty'),
          successBuilder: (_, data, _) => Text('data ${data.join(',')}'),
        ),
      ),
    ),
  );
}

void main() {
  test('LoadableState compares by value', () {
    expect(
      const LoadableState<int>(data: 1),
      const LoadableState<int>(data: 1),
    );
    expect(
      const LoadableState<int>(data: 1),
      isNot(const LoadableState<int>(isLoading: true)),
    );
  });

  testWidgets('loading shows the skeleton', (tester) async {
    await _pump(tester, const _State(isLoading: true));
    expect(find.text('skeleton'), findsOneWidget);
  });

  testWidgets('error shows the error message', (tester) async {
    await _pump(tester, const _State(errorMessage: 'boom'));
    expect(find.textContaining('boom'), findsOneWidget);
  });

  testWidgets('null data shows nothing', (tester) async {
    await _pump(tester, const _State());
    expect(find.text('skeleton'), findsNothing);
    expect(find.text('empty'), findsNothing);
  });

  testWidgets('empty list shows emptyBuilder', (tester) async {
    await _pump(tester, const _State(data: []));
    expect(find.text('empty'), findsOneWidget);
  });

  testWidgets('data shows successBuilder', (tester) async {
    await _pump(tester, const _State(data: ['a', 'b']));
    expect(find.text('data a,b'), findsOneWidget);
  });
}
