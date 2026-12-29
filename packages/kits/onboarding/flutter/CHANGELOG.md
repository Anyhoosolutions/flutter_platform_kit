## 0.0.1

- `OnboardingFlow` with `OnboardingInfoStep` and `OnboardingFormStep` (ready-made text and choice fields).
- `OnboardingCubit<U>` saves the collected values through the auth cubit.
- `decideOnboardingRedirect` and `safeRedirectTarget` for the app's router guard.
- `OnboardingGate` for in-place onboarding, and `OnboardingFlow.onSkip`.
- `decideSignedOutRedirect`: the signed-out half of the router guard (`SignedOutStay`, `SignedOutGoToLogin(from)`).
