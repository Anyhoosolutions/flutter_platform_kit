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
