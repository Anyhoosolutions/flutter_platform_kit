/// The texts the flow shows itself. The app passes its own (translated) ones.
class OnboardingLabels {
  const OnboardingLabels({
    this.next = 'Next',
    this.back = 'Back',
    this.finish = 'Finish',
    this.skip = 'Skip',
    this.skipAll = 'Skip for now',
    this.error = 'Something went wrong. Please try again.',
    this.required = 'Required',
  });

  final String next;
  final String back;
  final String finish;
  final String skip;

  /// The button for [OnboardingFlow.onSkip], which leaves the whole flow, not just one step.
  final String skipAll;

  /// Shown above the buttons when saving failed. Pressing [finish] again retries.
  final String error;

  /// Shown by the ready-made fields when a required value is missing.
  final String required;
}
