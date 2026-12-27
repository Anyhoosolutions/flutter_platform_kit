import 'package:anyhoo_app_shell/anyhoo_app_shell.dart';
import 'package:anyhoo_auth/anyhoo_auth.dart';
import 'package:anyhoo_collaboration_flutter/src/cubit/accept_invite_code_cubit.dart';
import 'package:anyhoo_collaboration_flutter/src/cubit/collaboration_cubit.dart';
import 'package:anyhoo_collaboration_flutter/src/link/invite_link_builder.dart';
import 'package:anyhoo_collaboration_flutter/src/repository/collaborative_document_repository.dart';
import 'package:anyhoo_collaboration_flutter/src/repository/firestore_collaborative_document_repository.dart';
import 'package:anyhoo_collaboration_flutter/src/repository/firestore_invite_code_repository.dart';
import 'package:anyhoo_collaboration_flutter/src/repository/in_memory_repositories.dart';
import 'package:anyhoo_collaboration_flutter/src/repository/invite_code_repository.dart';
import 'package:anyhoo_collaboration_models/anyhoo_collaboration_models.dart';
import 'package:anyhoo_firebase/anyhoo_firebase.dart';
import 'package:anyhoo_models/anyhoo_models.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Collaboration as one entry in an app's feature list: the repositories, [CollaborationCubit], the `/share` page and
/// the accept-invite page.
///
/// [AppUser] is the app's user type, the same one its `AnyhooAuthCubit` has.
///
/// The app's repository providers must supply a [PublicProfileRepository], and a [FirestoreService] unless [fake].
///
/// The pages are the app's, because they use its strings and router. [sharePage] shows a share sheet and reads
/// [CollaborationCubit]; [acceptInvitePage] reads [AcceptInviteCodeCubit], which already has the code loading.
class CollaborationFeature<AppUser extends AnyhooUser> extends AnyhooFeature {
  CollaborationFeature({
    required this.inviteLinks,
    required this.sharePage,
    required this.acceptInvitePage,
    this.fake = false,
  });

  /// Its `acceptInvitePath` is also the path of the accept-invite page.
  final InviteLinkBuilder inviteLinks;

  /// [document] is null when `/share` was opened from a link.
  final Widget Function(BuildContext context, CollaborativeDocument? document) sharePage;

  final WidgetBuilder acceptInvitePage;

  /// Keeps everything in memory, for the fake environment, widgetbook and tests.
  final bool fake;

  // Kept here so the fake data survives a sign-out, which rebuilds the providers.
  late final _fakeInviteCodes = InMemoryInviteCodeRepository();
  late final _fakeDocuments = InMemoryCollaborativeDocumentRepository();

  @override
  List<RepositoryProvider<dynamic>> repositories() => [
    RepositoryProvider<InviteLinkBuilder>.value(value: inviteLinks),
    RepositoryProvider<InviteCodeRepository>(
      create: (context) =>
          fake ? _fakeInviteCodes : FirestoreInviteCodeRepository(firestoreService: context.read<FirestoreService>()),
    ),
    RepositoryProvider<CollaborativeDocumentRepository>(
      create: (context) => fake
          ? _fakeDocuments
          : FirestoreCollaborativeDocumentRepository(firestoreService: context.read<FirestoreService>()),
    ),
  ];

  @override
  List<BlocProvider<dynamic>> blocs(AnyhooAuthCubit<dynamic> authCubit) => [
    BlocProvider<CollaborationCubit>(
      create: (context) => CollaborationCubit(
        inviteCodeRepository: context.read<InviteCodeRepository>(),
        collaborativeDocumentRepository: context.read<CollaborativeDocumentRepository>(),
        inviteLinkBuilder: context.read<InviteLinkBuilder>(),
        publicProfiles: context.read<PublicProfileRepository>(),
      ),
    ),
  ];

  @override
  List<FeatureRoute> routes() => [
    FeatureRoute(
      path: '/share',
      builder: (context, _, extra) => sharePage(context, extra is CollaborativeDocument ? extra : null),
    ),
    FeatureRoute(
      path: inviteLinks.acceptInvitePath(':code'),
      builder: (context, parameters, _) => BlocProvider<AcceptInviteCodeCubit>(
        // A new code is a new cubit, also when the page widget is reused.
        key: ValueKey(parameters['code']),
        create: (context) => AcceptInviteCodeCubit(
          inviteCodeRepository: context.read<InviteCodeRepository>(),
          // The app's auth guard keeps signed-out visitors away from this page.
          currentUserId: context.read<AnyhooAuthCubit<AppUser>>().state.user!.id,
          publicProfiles: context.read<PublicProfileRepository>(),
        )..getCode(parameters['code']!),
        child: Builder(builder: acceptInvitePage),
      ),
    ),
  ];
}
