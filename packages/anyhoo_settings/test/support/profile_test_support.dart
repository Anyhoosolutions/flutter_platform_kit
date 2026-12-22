import 'package:anyhoo_auth/anyhoo_auth.dart';
import 'package:anyhoo_models/anyhoo_models.dart';
import 'package:anyhoo_settings/anyhoo_settings.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:mocktail/mocktail.dart';

class TestUser implements AnyhooUser {
  const TestUser({
    required this.id,
    this.name = '',
    this.email = '',
    this.emailVerified = false,
    this.isAnonymous = false,
    this.photoUrl = '',
    this.providerIds = const [],
  });

  @override
  final String id;
  final String name;
  final String email;
  final bool emailVerified;
  final bool isAnonymous;
  final String photoUrl;
  final List<String> providerIds;

  TestUser copyWith({String? name}) => TestUser(
    id: id,
    name: name ?? this.name,
    email: email,
    emailVerified: emailVerified,
    isAnonymous: isAnonymous,
    photoUrl: photoUrl,
    providerIds: providerIds,
  );

  @override
  Map<String, dynamic> toJson() => {'id': id};
}

const testAdapter = ProfileUserAdapter<TestUser>(identityOf: _identityOf, withName: _withName);

ProfileIdentity _identityOf(TestUser user) => ProfileIdentity(
  name: user.name,
  photoUrl: user.photoUrl,
  email: user.email,
  emailVerified: user.emailVerified,
  isAnonymous: user.isAnonymous,
  providerIds: user.providerIds,
);

TestUser _withName(TestUser user, String name) => user.copyWith(name: name);

class MemoryPublicProfileRepository implements PublicProfileRepository {
  final profiles = <String, PublicProfile>{};

  @override
  Future<PublicProfile?> get(String userId) async => profiles[userId];

  @override
  Future<void> save(PublicProfile profile) async {
    profiles[profile.id] = profile;
  }

  @override
  Stream<PublicProfile?> watch(String userId) async* {
    yield profiles[userId];
  }
}

/// An auth cubit that holds one user and records what the profile cubit asks of it.
class FakeAuthCubit extends MockCubit<AnyhooAuthState<TestUser>> implements AnyhooAuthCubit<TestUser> {
  FakeAuthCubit(this.user, {this.deleteError});

  TestUser user;
  Object? deleteError;
  String? updatedDisplayName;

  @override
  AnyhooAuthState<TestUser> get state => AnyhooAuthState<TestUser>(user: user);

  @override
  Future<void> updateDisplayName(String displayName) async {
    updatedDisplayName = displayName;
  }

  @override
  Future<void> saveUser(TestUser user) async {
    this.user = user;
  }

  @override
  Future<void> sendEmailVerification() async {}

  @override
  Future<void> updatePassword({required String currentPassword, required String newPassword}) async {}

  @override
  Future<void> deleteAccount({String? currentPassword}) async {
    final error = deleteError;
    if (error != null) {
      throw error;
    }
  }

  @override
  Future<void> logout() async {}
}

String _joinList(Iterable<String> labels) {
  final list = labels.toList();
  if (list.length <= 2) {
    return list.join(' and ');
  }
  return '${list.sublist(0, list.length - 1).join(', ')} and ${list.last}';
}

final testStrings = ProfileStrings(
  header: 'Profile',
  nameNotSet: 'Name not set',
  editName: 'Edit',
  editNameTitle: 'Display name',
  editNameHint: 'Your name',
  privateRelay: 'Apple private relay',
  notVerified: 'Not verified',
  sendVerification: 'Send verification email',
  signInMethods: 'Sign-in methods',
  changePassword: 'Change password',
  currentPassword: 'Current password',
  newPassword: 'New password',
  logout: 'Log out',
  deleteAccount: 'Delete account',
  deleteAccountTitle: 'Delete account?',
  deleteAccountBody: 'This cannot be undone.',
  deleteAccountConfirm: 'Delete',
  cancel: 'Cancel',
  save: 'Save',
  guest: 'Signed in as a guest',
  noEmail: 'No email',
  verified: 'Verified',
  providerEmail: 'Email and password',
  providerGoogle: 'Google',
  providerApple: 'Apple',
  providerPhone: 'Phone',
  providerUnknown: 'Unknown',
  nameSaved: 'Display name saved.',
  verificationSent: 'Verification email sent.',
  passwordChanged: 'Password changed.',
  wrongPassword: 'Wrong password.',
  weakPassword: 'Weak password.',
  recentLoginRequired: 'Log in again first.',
  genericError: 'Something went wrong.',
  formatList: _joinList,
);
