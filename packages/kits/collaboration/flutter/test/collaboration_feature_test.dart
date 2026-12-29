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
  final saved = <PublicProfile>[];

  @override
  Future<void> save(PublicProfile profile) async => saved.add(profile);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

InviteCode _invite(String code) => InviteCode(
  code: code,
  targetDocId: 'doc1',
  targetCollection: 'lists',
  permission: CollaborationRole.viewer,
  previewData: const PreviewData(title: 'List', description: '', ownerDisplayName: 'Owner'),
  createdById: 'owner',
  expiresAt: DateTime.now().add(const Duration(hours: 1)),
  isSingleUse: false,
  usedCount: 0,
  createdAt: DateTime.now(),
  updatedAt: DateTime.now(),
);

void main() {
  final feature = CollaborationFeature<_User>(
    inviteLinks: const InviteLinkBuilder(baseUrl: 'https://app.example.com'),
    sharePage: (context, document) => Text('share ${document?.id}'),
    acceptInvitePage: (context) => BlocBuilder<AcceptInviteCodeCubit, AcceptInviteCodeState>(
      builder: (context, state) => Text(state.errorMessage == null ? 'loaded' : 'no such code'),
    ),
    fake: true,
  );

  /// What the shell and the app's one feature route do.
  Widget app(String location, {CollaborationFeature<_User>? using, PublicProfileRepository? profiles}) {
    final used = using ?? feature;
    final features = <AnyhooFeature>[used];
    final authCubit = _AuthCubit();
    return Directionality(
      textDirection: TextDirection.ltr,
      child: MultiRepositoryProvider(
        providers: [
          RepositoryProvider<PublicProfileRepository>.value(value: profiles ?? _Profiles()),
          ...used.repositories(),
        ],
        child: MultiBlocProvider(
          providers: [
            BlocProvider<AnyhooAuthCubit<_User>>.value(value: authCubit),
            ...used.blocs(authCubit),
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

  testWidgets('repositories and invite links can come from the app', (tester) async {
    final inviteCodes = InMemoryInviteCodeRepository();
    final documents = InMemoryCollaborativeDocumentRepository();
    const links = InviteLinkBuilder(baseUrl: 'https://fake.example.com');
    late BuildContext seen;
    final custom = CollaborationFeature<_User>(
      inviteLinks: const InviteLinkBuilder(baseUrl: 'https://app.example.com'),
      sharePage: (context, document) {
        seen = context;
        return const Text('share');
      },
      acceptInvitePage: (context) => const Text('accept'),
      inviteCodeRepositoryOf: (context) => inviteCodes,
      collaborativeDocumentRepositoryOf: (context) => documents,
      inviteLinksOf: (context) => links,
    );

    await tester.pumpWidget(app('/share', using: custom));

    expect(seen.read<InviteCodeRepository>(), same(inviteCodes));
    expect(seen.read<CollaborativeDocumentRepository>(), same(documents));
    expect(seen.read<InviteLinkBuilder>(), same(links));
  });

  testWidgets('without overrides the feature keeps the fake repositories and its own invite links', (tester) async {
    late BuildContext seen;
    final plain = CollaborationFeature<_User>(
      inviteLinks: const InviteLinkBuilder(baseUrl: 'https://app.example.com'),
      sharePage: (context, document) {
        seen = context;
        return const Text('share');
      },
      acceptInvitePage: (context) => const Text('accept'),
      fake: true,
    );

    await tester.pumpWidget(app('/share', using: plain));

    expect(seen.read<InviteCodeRepository>(), isA<InMemoryInviteCodeRepository>());
    expect(seen.read<InviteLinkBuilder>().baseUrl, 'https://app.example.com');
  });

  group('accept timeout', () {
    Future<Duration> timeoutOf(WidgetTester tester, {Duration? acceptTimeout}) async {
      late Duration seen;
      final custom = CollaborationFeature<_User>(
        inviteLinks: const InviteLinkBuilder(baseUrl: 'https://app.example.com'),
        sharePage: (context, document) => const Text('share'),
        acceptInvitePage: (context) {
          seen = context.read<AcceptInviteCodeCubit>().acceptTimeout;
          return const Text('accept');
        },
        fake: true,
        acceptTimeout: acceptTimeout ?? AcceptInviteCodeCubit.defaultAcceptTimeout,
      );
      await tester.pumpWidget(app('/invite/abc', using: custom));
      return seen;
    }

    testWidgets('waits 15 seconds by default, for a cold start', (tester) async {
      expect(await timeoutOf(tester), const Duration(seconds: 15));
    });

    testWidgets('takes the app\'s timeout', (tester) async {
      expect(await timeoutOf(tester, acceptTimeout: const Duration(seconds: 30)), const Duration(seconds: 30));
    });
  });

  group('accepting an invite', () {
    CollaborationFeature<_User> acceptingFeature({PublicProfile Function(_User user)? profileOf}) {
      return CollaborationFeature<_User>(
        inviteLinks: const InviteLinkBuilder(baseUrl: 'https://app.example.com'),
        sharePage: (context, document) => const Text('share'),
        acceptInvitePage: (context) => BlocBuilder<AcceptInviteCodeCubit, AcceptInviteCodeState>(
          builder: (context, state) {
            final data = state.data;
            if (data is! AcceptInviteCodeLoadedInviteCodeStateData) return const Text('loading');
            return GestureDetector(
              onTap: () => context.read<AcceptInviteCodeCubit>().acceptInvite(data.inviteCode),
              child: const Text('accept'),
            );
          },
        ),
        inviteCodeRepositoryOf: (context) => InMemoryInviteCodeRepository(inviteCodes: {'abc': _invite('abc')}),
        profileOf: profileOf,
      );
    }

    testWidgets('profileOf publishes the joiner\'s profile', (tester) async {
      final profiles = _Profiles();
      await tester.pumpWidget(
        app(
          '/invite/abc',
          using: acceptingFeature(
            profileOf: (user) => PublicProfile(id: user.id, displayName: 'Ada', photoUrl: ''),
          ),
          profiles: profiles,
        ),
      );
      await tester.pump();
      await tester.tap(find.text('accept'));
      await tester.pumpAndSettle();

      expect(profiles.saved.map((profile) => (profile.id, profile.displayName)), [('u1', 'Ada')]);
    });

    testWidgets('without profileOf nothing is published', (tester) async {
      final profiles = _Profiles();
      await tester.pumpWidget(app('/invite/abc', using: acceptingFeature(), profiles: profiles));
      await tester.pump();
      await tester.tap(find.text('accept'));
      await tester.pumpAndSettle();

      expect(profiles.saved, isEmpty);
    });
  });
}
