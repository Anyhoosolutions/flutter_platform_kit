import 'package:anyhoo_auth/anyhoo_auth.dart';
import 'package:anyhoo_collaboration_flutter/anyhoo_collaboration_flutter.dart';
import 'package:flutter_test/flutter_test.dart';

class _MemoryProfiles implements PublicProfileRepository {
  final saved = <PublicProfile>[];
  Object? failWith;

  @override
  Future<PublicProfile?> get(String userId) async => null;

  @override
  Stream<PublicProfile?> watch(String userId) => const Stream.empty();

  @override
  Future<void> save(PublicProfile profile) async {
    if (failWith != null) throw failWith!;
    saved.add(profile);
  }
}

void main() {
  const document = CollaborativeDocumentImpl(
    id: 'r1',
    ownerId: 'owner',
    title: 'Pasta',
    ownerName: 'Owner',
    collection: 'recipes',
    accessIds: ['owner'],
  );
  const profile = PublicProfile(id: 'owner', displayName: 'Owner', photoUrl: '');

  late InMemoryInviteCodeRepository invites;
  late InMemoryCollaborativeDocumentRepository documents;
  late _MemoryProfiles profiles;

  CollaborationCubit build({String baseUrl = 'https://app.example.com'}) => CollaborationCubit(
    inviteCodeRepository: invites,
    collaborativeDocumentRepository: documents,
    inviteLinkBuilder: InviteLinkBuilder(baseUrl: baseUrl),
    publicProfiles: profiles,
  );

  Future<CollaborationState> requestLink(CollaborationCubit cubit, {PublicProfile? profile}) {
    final result = cubit.stream.firstWhere(
      (s) => s.data is CollaborationStateDataLinkCreated || s.errorMessage != null,
    );
    cubit.getLink(document, CollaborationRole.viewer, action: CollaborationAction.copy, profile: profile);
    return result;
  }

  String linkOf(CollaborationState s) => (s.data! as CollaborationStateDataLinkCreated).link;

  setUp(() {
    invites = InMemoryInviteCodeRepository();
    documents = InMemoryCollaborativeDocumentRepository();
    profiles = _MemoryProfiles();
  });

  test('emits a full invite URL and stores the code', () async {
    final state = await requestLink(build());

    expect(linkOf(state), matches(RegExp(r'^https://app\.example\.com/invite/[^/]{6}$')));
    expect(invites.inviteCodes, hasLength(1));
    final code = invites.inviteCodes.values.single;
    expect(code.targetCollection, 'recipes');
    expect(code.targetDocId, 'r1');
    expect(code.createdById, 'owner');
    expect(code.previewData.description, '', reason: 'a missing description becomes empty');
    expect(state.isCollaborated, isTrue);
  });

  test('turns the document collaborative', () async {
    await requestLink(build());
    final settings = await documents.getCollaborationSettings('recipes', 'r1');
    expect(settings?.isCollaborative, isTrue);
  });

  test('reuses the same code for repeated requests', () async {
    final cubit = build();
    final first = await requestLink(cubit);
    final second = await requestLink(cubit);
    expect(linkOf(second), linkOf(first));
    expect(invites.inviteCodes, hasLength(1));
  });

  test('uses a separate code for each role', () async {
    final cubit = build();
    await requestLink(cubit);
    final result = cubit.stream.firstWhere((s) => s.data is CollaborationStateDataLinkCreated);
    cubit.getLink(document, CollaborationRole.editor, action: CollaborationAction.copy);
    await result;
    expect(invites.inviteCodes, hasLength(2));
  });

  test('renews a code that is about to expire', () async {
    final cubit = CollaborationCubit(
      inviteCodeRepository: invites,
      collaborativeDocumentRepository: documents,
      inviteLinkBuilder: const InviteLinkBuilder(baseUrl: 'https://app.example.com'),
      expiryTime: const Duration(hours: 1),
      expiryRenewalTime: const Duration(hours: 2),
    );
    final first = await requestLink(cubit);
    final second = await requestLink(cubit);
    expect(linkOf(second), linkOf(first), reason: 'renewed, not replaced');
    expect(invites.inviteCodes, hasLength(1));
  });

  test('surfaces a missing base URL as errorMessage', () async {
    final state = await requestLink(build(baseUrl: ''));
    expect(state.errorMessage, contains('INVITE_BASE_URL'));
    expect(state.data, isNull);
  });

  test('publishes the owner profile, and a failure does not stop the link', () async {
    final ok = await requestLink(build(), profile: profile);
    expect(linkOf(ok), isNotEmpty);
    expect(profiles.saved, [profile]);

    profiles.failWith = Exception('denied');
    final failed = await requestLink(build(), profile: profile);
    expect(failed.data, isA<CollaborationStateDataLinkCreated>());
  });

  test('custom accept-invite path', () {
    const builder = InviteLinkBuilder(baseUrl: 'https://x.test/', acceptInvitePath: _joinPath);
    expect(builder.build('abc123').toString(), 'https://x.test/join?code=abc123');
  });

  test('changeCollaborationStatus and loadCollaborationSettings', () async {
    final cubit = build();
    await cubit.changeCollaborationStatus(document, true);
    await cubit.loadCollaborationSettings(document);
    expect(cubit.state.isCollaborated, isTrue);
    await cubit.changeCollaborationStatus(document, false);
    await cubit.loadCollaborationSettings(document);
    expect(cubit.state.isCollaborated, isFalse);
  });

  test('changeCollaborationStatus awaits the change and emits the new state', () async {
    final cubit = build();
    await requestLink(cubit);

    await cubit.changeCollaborationStatus(document, false);

    expect((await documents.getCollaborationSettings('recipes', 'r1'))?.isCollaborative, isFalse);
    expect(cubit.state.isCollaborated, isFalse);
    expect(cubit.state.data, isNull, reason: 'the link is dropped when sharing stops');
  });

  test('the state says which role the link is for', () async {
    final cubit = build();
    final state = await requestLink(cubit);
    expect((state.data! as CollaborationStateDataLinkCreated).role, CollaborationRole.viewer);
    expect((state.data! as CollaborationStateDataLinkCreated).action, CollaborationAction.copy);
  });

  test('a link without an action has a null action', () async {
    final cubit = build();
    final result = cubit.stream.firstWhere((s) => s.data is CollaborationStateDataLinkCreated);
    await cubit.getLink(document, CollaborationRole.editor);
    final data = (await result).data! as CollaborationStateDataLinkCreated;
    expect(data.action, isNull);
    expect(data.role, CollaborationRole.editor);
  });

  test('setSharing(false) stops sharing and drops the link', () async {
    final cubit = build();
    await requestLink(cubit);

    await cubit.setSharing(document, false, role: CollaborationRole.viewer);

    expect((await documents.getCollaborationSettings('recipes', 'r1'))?.isCollaborative, isFalse);
    expect(cubit.state.isCollaborated, isFalse);
    expect(cubit.state.data, isNull);
  });

  test('setSharing(true) after off reuses the code and shares again, even though the code is still valid', () async {
    final cubit = build();
    final first = await requestLink(cubit);
    await cubit.setSharing(document, false, role: CollaborationRole.viewer);

    final again = cubit.stream.firstWhere((s) => s.data is CollaborationStateDataLinkCreated);
    await cubit.setSharing(document, true, role: CollaborationRole.viewer);

    expect(linkOf(await again), linkOf(first));
    expect(invites.inviteCodes, hasLength(1));
    expect((await documents.getCollaborationSettings('recipes', 'r1'))?.isCollaborative, isTrue);
  });

  test('asking again for a link after sharing was turned off turns it back on', () async {
    final cubit = build();
    await requestLink(cubit);
    await cubit.changeCollaborationStatus(document, false);

    await requestLink(cubit);

    expect((await documents.getCollaborationSettings('recipes', 'r1'))?.isCollaborative, isTrue);
  });
}

String _joinPath(String code) => '/join?code=$code';
