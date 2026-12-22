# anyhoo_settings

Pages that nearly every Anyhoo app has: **profile**, and (coming in this package) a standard **about** page and a
gated **debug** page. No dependency on any app, router or translation library: the app passes in strings and maps its
own user type.

## Profile

`ProfilePage<T>` shows the display name (editable), avatar, email and verified state, sign-in methods, change
password, log out and delete account. `ProfileCubit<T>` does the work and keeps the error mapping
(`wrong-password`, `weak-password`, `requires-recent-login`, `no-user`).

### 1. Map your user

`AnyhooUser` only has an `id`, so say where the profile fields live on your user:

```dart
final profileAdapter = ProfileUserAdapter<User>(
  identityOf: (user) => ProfileIdentity(
    name: user.name,
    photoUrl: user.photoUrl,
    email: user.email,
    emailVerified: user.emailVerified,
    isAnonymous: user.isAnonymous,
    providerIds: user.providerIds,
  ),
  withName: (user, name) => user.copyWith(name: name),
);
```

### 2. Map your strings

`ProfileStrings` has one required field per string, so a string added later fails to compile until you map it:

```dart
ProfileStrings profileStrings(Translations t) => ProfileStrings(
  header: t.profilePage.header,
  nameNotSet: t.profilePage.nameNotSet,
  // ... one line per field, see ProfileStrings
  logout: t.appShell.menu.logout,
  formatList: t.formatList,
);
```

### 3. Provide and show it

```dart
BlocProvider(
  create: (context) => ProfileCubit<User>(
    publicProfiles: context.read<PublicProfileCubit>(),
    authCubit: context.read<AnyhooAuthCubit<User>>(),
    adapter: profileAdapter,
  )..load(),
  child: ProfilePage<User>(
    strings: profileStrings(Translations.of(context)),
    extraSections: [Text(t.profilePage.collaborationNote)], // optional, shown under the profile card
  ),
);
```
