import 'package:flutter/material.dart';

/// One page of an [OnboardingFlow].
sealed class OnboardingStep {
  const OnboardingStep({required this.title, this.skippable = false});

  final String title;

  /// Shows a skip button. A skipped form step leaves its key out of the result map.
  final bool skippable;
}

/// A page that only shows something: a title, some text and an optional image.
class OnboardingInfoStep extends OnboardingStep {
  const OnboardingInfoStep({required super.title, this.body, this.image, super.skippable});

  final String? body;
  final Widget? image;
}

/// What a form step gives its [OnboardingFormStep.builder].
class OnboardingField {
  const OnboardingField({required this.value, required this.onChanged, this.enabled = true, this.errorText});

  /// The current value, or null if nothing has been entered.
  final Object? value;

  /// Call with each new value.
  final ValueChanged<Object?> onChanged;

  /// False while the flow is saving.
  final bool enabled;

  /// The validator's message, once the user has changed the value.
  final String? errorText;
}

/// One selectable answer of [OnboardingFormStep.choice].
class OnboardingChoice<T> {
  const OnboardingChoice({required this.value, required this.label});

  final T value;
  final String label;
}

/// A page that collects one value, stored in the result map under [key].
class OnboardingFormStep extends OnboardingStep {
  const OnboardingFormStep({
    required this.key,
    required super.title,
    required this.builder,
    this.body,
    this.validator,
    super.skippable,
  });

  /// A text field. A required field is complete when it has text other than spaces.
  factory OnboardingFormStep.text({
    required String key,
    required String title,
    String? body,
    String? label,
    String? hint,
    String requiredMessage = 'Required',
    bool required = true,
    bool skippable = false,
    TextInputType? keyboardType,
    TextCapitalization textCapitalization = TextCapitalization.none,
  }) {
    return OnboardingFormStep(
      key: key,
      title: title,
      body: body,
      skippable: skippable,
      validator: required ? (value) => value is String && value.trim().isNotEmpty ? null : requiredMessage : null,
      builder: (context, field) => _TextFieldStep(
        field: field,
        label: label,
        hint: hint,
        keyboardType: keyboardType,
        textCapitalization: textCapitalization,
      ),
    );
  }

  /// A list of answers, one of which can be picked. The value is the picked [OnboardingChoice.value].
  static OnboardingFormStep choice<T>({
    required String key,
    required String title,
    required List<OnboardingChoice<T>> options,
    String? body,
    String requiredMessage = 'Required',
    bool required = true,
    bool skippable = false,
  }) {
    return OnboardingFormStep(
      key: key,
      title: title,
      body: body,
      skippable: skippable,
      validator: required ? (value) => value == null ? requiredMessage : null : null,
      builder: (context, field) {
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final option in options)
              ListTile(
                key: ValueKey('onboarding_choice_${option.value}'),
                enabled: field.enabled,
                selected: field.value == option.value,
                title: Text(option.label),
                trailing: field.value == option.value ? const Icon(Icons.check) : null,
                onTap: () => field.onChanged(option.value),
              ),
            if (field.errorText != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(field.errorText!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
              ),
          ],
        );
      },
    );
  }

  /// Where the value goes in the result map.
  final String key;

  final String? body;

  /// Builds the input. Call [OnboardingField.onChanged] with each new value.
  final Widget Function(BuildContext context, OnboardingField field) builder;

  /// Returns a message when the value is not acceptable, or null when it is. Next stays disabled until it
  /// returns null. Without a validator the step is always complete.
  final String? Function(Object? value)? validator;

  bool isComplete(Object? value) => validator?.call(value) == null;
}

class _TextFieldStep extends StatefulWidget {
  const _TextFieldStep({
    required this.field,
    this.label,
    this.hint,
    this.keyboardType,
    required this.textCapitalization,
  });

  final OnboardingField field;
  final String? label;
  final String? hint;
  final TextInputType? keyboardType;
  final TextCapitalization textCapitalization;

  @override
  State<_TextFieldStep> createState() => _TextFieldStepState();
}

class _TextFieldStepState extends State<_TextFieldStep> {
  late final _controller = TextEditingController(text: widget.field.value as String? ?? '');

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _controller,
      enabled: widget.field.enabled,
      keyboardType: widget.keyboardType,
      textCapitalization: widget.textCapitalization,
      decoration: InputDecoration(labelText: widget.label, hintText: widget.hint, errorText: widget.field.errorText),
      onChanged: widget.field.onChanged,
    );
  }
}
