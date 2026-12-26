import 'package:anyhoo_app_shell/anyhoo_app_shell.dart';
import 'package:anyhoo_auth/anyhoo_auth.dart';
import 'package:anyhoo_collaboration_flutter/anyhoo_collaboration_flutter.dart';
import 'package:anyhoo_models/anyhoo_models.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

class _User implements AnyhooUser {
  @override
  String get id => 'u1';

  @override
  Map<String, dynamic> toJson() => {'id': id};
}

class _AuthCubit extends Cubit<AnyhooAuthState<_User>> implements AnyhooAuthCubit<_User> {
  _AuthCubit() : super(AnyhooAuthState<_User>(user: _User()));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Profiles implements PublicProfileRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  final feature = CollaborationFeature<_User>(
    inviteLinks: const InviteLinkBuilder(baseUrl: 'https://app.example.com'),
    sharePage: (context, document) => Text('share ${document?.id}'),
    acceptInvitePage: (context) => BlocBuilder<AcceptInviteCodeCubit, AcceptInviteCodeState>(
      builder: (context, state) => Text(state.errorMessage == null ? 'loaded' : 'no such code'),
    ),
    fake: true,
  );
  final features = <AnyhooFeature>[feature];

  /// What the shell and the app's one feature route do.
  Widget app(String location) {
    final authCubit = _AuthCubit();
    return Directionality(
      textDirection: TextDirection.ltr,
      child: MultiRepositoryProvider(
        providers: [
          RepositoryProvider<PublicProfileRepository>.value(value: _Profiles()),
          ...feature.repositories(),
        ],
        child: MultiBlocProvider(
          providers: [
            BlocProvider<AnyhooAuthCubit<_User>>.value(value: authCubit),
            ...feature.blocs(authCubit),
          ],
          child: Builder(builder: (context) => features.match(Uri.parse(location))!.build(context)),
        ),
      ),
    );
  }

  testWidgets('/share builds the app share page', (tester) async {
    await tester.pumpWidget(app('/share'));
    expect(find.text('share null'), findsOneWidget);
  });

  testWidgets('the invite link builds the accept page with the code loading', (tester) async {
    await tester.pumpWidget(app('/invite/unknown'));
    await tester.pump();
    expect(find.text('no such code'), findsOneWidget);
  });
}
