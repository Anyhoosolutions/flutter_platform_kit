# anyhoo_onboarding

First-run onboarding for Anyhoo apps. The app says what the steps are and what to do with the values; the package
does the rest.

The package never names a route, so it works with any router.

## `OnboardingFlow`

Steps are shown one at a time with Back, Next (Finish on the last step) and progress dots. Info steps and form
steps can be mixed in any order. Everything the user enters ends up in one map, passed to `onFinish`.

```dart
OnboardingFlow(
  steps: [
    OnboardingInfoStep(title: 'Welcome', body: 'A few words about the app.'),
    OnboardingInfoStep(title: 'Plan your day', body: 'More words.'),
    OnboardingFormStep.text(key: 'name', title: 'What should we call you?', label: 'Name'),
  ],
  initialValues: {'name': user.name},
  onFinish: (values) => save(values['name'] as String),
)
```

- A form step is complete when its `validator` returns null. Next stays disabled until then. The ready-made
  `OnboardingFormStep.text` and `OnboardingFormStep.choice` come with a "required" validator. For anything else,
  pass your own `builder` and `validator` to `OnboardingFormStep`.
- `skippable: true` shows a Skip button. A skipped form step leaves its key out of the map.
- `onFinish` may return a `Future`. Returning `false` or throwing shows an error and Finish can be pressed again.
  Pass `isSaving` and `hasError` if you save somewhere else, such as a cubit.
- The flow is pure presentation and follows `Theme.of(context)`. Its own texts (Next, Back, ...) are defaults you
  override with `labels: OnboardingLabels(...)`.

## `OnboardingCubit<U>`

Saves what the flow collected through `AnyhooAuthCubit<U>.saveUser`. `applyValues` returns the user to save, so
it sets the app's own "onboarding done" flag too. `complete` returns false on failure, so it fits `onFinish`
directly. The cubit state has `isSaving` and `hasError` for the flow.

```dart
BlocProvider(
  create: (context) => OnboardingCubit<User>(
    authCubit: context.read(),
    applyValues: (user, values) async => user.copyWith(
      name: (values['name'] as String).trim(),
      onboardingCompleted: true,
    ),
  ),
  child: BlocBuilder<OnboardingCubit<User>, OnboardingState>(
    builder: (context, state) => OnboardingFlow(
      steps: steps,
      isSaving: state.isSaving,
      hasError: state.hasError,
      onFinish: context.read<OnboardingCubit<User>>().complete,
    ),
  ),
)
```

## Router guard helper

`decideOnboardingRedirect` is a pure function the app calls from its own guard in place of copied branches. It
returns data (`OnboardingStay`, `OnboardingGoToOnboarding(from)`, `OnboardingLeave(from)`), never a route.
`from` is only passed on if `safeRedirectTarget` accepts it: a same-app path, not `//x`, no backslash, no scheme
or authority, and not the login or onboarding path (change them with `authFlowPaths`).

```dart
final redirect = decideOnboardingRedirect(
  signedIn: signedIn,
  onboarded: user?.onboardingCompleted ?? false,
  topIsLogin: top is LoginRoute,
  topIsOnboarding: top is OnboardingRoute,
  from: top is LoginRoute ? top.from : (incoming ?? liveLocation()),
);
return switch (redirect) {
  OnboardingGoToOnboarding(:final from) => [OnboardingRoute(from: from)],
  OnboardingLeave(:final from) => [...restore(from), const MainShell()],
  OnboardingStay() => proposed,
};
```

For `OnboardingLeave`, pass the `from` of the page being left.

### Signed out

`decideSignedOutRedirect` is the other half: call it when nobody is signed in. It returns `SignedOutStay` (the user
is on the login page, or `location` is one of the app's `publicPaths`) or `SignedOutGoToLogin(from)`, where `from`
is the location the user was heading to if `safeRedirectTarget` accepts it.

```dart
if (!signedIn) {
  return switch (decideSignedOutRedirect(
    topIsLogin: top is LoginRoute,
    location: incoming ?? liveLocation(),
    publicPaths: {'/login', '/about'},
  )) {
    SignedOutGoToLogin(:final from) => [LoginRoute(from: from)],
    SignedOutStay() => proposed,
  };
}
```

Role checks and other app rules stay in the app's guard. The router implementation (kaisel, go_router) stays there too.

## `OnboardingGate`

For onboarding in place, inside the app shell, instead of on a route. The app computes `shouldShow` from its own
state (pass false until its data is ready). The gate shows the flow instead of `child`, leaves `child` alone
while `paused`, and remembers a skip per `scope`. A non-null `onSkip` lets the user skip: the flow gets a "Skip
for now" button (`OnboardingFlow.onSkip`).

```dart
OnboardingGate(
  shouldShow: needsPlayer,
  scope: club.id,
  paused: joiningClub,
  onSkip: isAdmin ? () {} : null,
  flowBuilder: (context, onSkip) => OnboardingFlow(steps: steps, onSkip: onSkip, onFinish: mine.createProfile),
  child: child,
)
```

The guard helper and the gate are independent, and neither needs the cubit.
