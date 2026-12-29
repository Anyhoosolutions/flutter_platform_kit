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
/// The app's repository providers must supply a [PublicProfileRepository], and a [FirestoreService] unless [fake] or
/// the repositories are given with [inviteCodeRepositoryOf] and [collaborativeDocumentRepositoryOf].
///
/// The pages are the app's, because they use its strings and router. [sharePage] shows a share sheet and reads
/// [CollaborationCubit]; [acceptInvitePage] reads [AcceptInviteCodeCubit], which already has the code loading.
class CollaborationFeature<AppUser extends AnyhooUser> extends AnyhooFeature {
  CollaborationFeature({
    required this.inviteLinks,
    required this.sharePage,
    required this.acceptInvitePage,
    this.fake = false,
    this.inviteCodeRepositoryOf,
    this.collaborativeDocumentRepositoryOf,
    this.inviteLinksOf,
    this.profileOf,
    this.acceptTimeout = AcceptInviteCodeCubit.defaultAcceptTimeout,
  });

  /// Its `acceptInvitePath` is also the path of the accept-invite page.
  final InviteLinkBuilder inviteLinks;

  /// [document] is null when `/share` was opened from a link.
  final Widget Function(BuildContext context, CollaborativeDocument? document) sharePage;

  final WidgetBuilder acceptInvitePage;

  /// Keeps everything in memory, for the fake environment, widgetbook and tests.
  final bool fake;

  /// Use these repositories instead of the Firestore ones, or the in-memory ones when [fake]. [context] is below the
  /// app's own repository providers, so an app whose repository bundle already has them reads them from there. An app
  /// whose fake data is tied to its own fake documents needs this, because the in-memory ones know nothing of it.
  final InviteCodeRepository Function(BuildContext context)? inviteCodeRepositoryOf;
  final CollaborativeDocumentRepository Function(BuildContext context)? collaborativeDocumentRepositoryOf;

  /// Builds the [InviteLinkBuilder] the cubits use, instead of [inviteLinks]. For an app whose fake environment has
  /// another base URL. The route path still comes from [inviteLinks].
  final InviteLinkBuilder Function(BuildContext context)? inviteLinksOf;

  /// The person's public profile (name and photo) from the app's user. With it, the accept-invite route publishes the
  /// joiner's profile when they accept, so the owner can see who joined. Without it, nothing is published.
  final PublicProfile Function(AppUser user)? profileOf;

  /// How long the accept-invite page waits for the Cloud Function to complete the acceptance. The default is 15 seconds,
  /// because the first call after a quiet period is a cold start.
  final Duration acceptTimeout;

  // Kept here so the fake data survives a sign-out, which rebuilds the providers.
  late final _fakeInviteCodes = InMemoryInviteCodeRepository();
  late final _fakeDocuments = InMemoryCollaborativeDocumentRepository();

  @override
  List<RepositoryProvider<dynamic>> repositories() => [
    RepositoryProvider<InviteLinkBuilder>(create: (context) => inviteLinksOf?.call(context) ?? inviteLinks),
    RepositoryProvider<InviteCodeRepository>(
      create: (context) =>
          inviteCodeRepositoryOf?.call(context) ??
          (fake ? _fakeInviteCodes : FirestoreInviteCodeRepository(firestoreService: context.read<FirestoreService>())),
    ),
    RepositoryProvider<CollaborativeDocumentRepository>(
      create: (context) =>
          collaborativeDocumentRepositoryOf?.call(context) ??
          (fake
              ? _fakeDocuments
              : FirestoreCollaborativeDocumentRepository(firestoreService: context.read<FirestoreService>())),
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
        create: (context) {
          // The app's auth guard keeps signed-out visitors away from this page.
          final user = context.read<AnyhooAuthCubit<AppUser>>().state.user!;
          return AcceptInviteCodeCubit(
            inviteCodeRepository: context.read<InviteCodeRepository>(),
            currentUserId: user.id,
            publicProfiles: context.read<PublicProfileRepository>(),
            currentProfile: profileOf?.call(user),
            acceptTimeout: acceptTimeout,
          )..getCode(parameters['code']!);
        },
        child: Builder(builder: acceptInvitePage),
      ),
    ),
  ];
}
