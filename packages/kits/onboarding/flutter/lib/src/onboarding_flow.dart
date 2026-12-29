import 'dart:async';

import 'package:flutter/material.dart';

import 'onboarding_labels.dart';
import 'onboarding_step.dart';

/// Shows [steps] one after the other and hands everything the user entered to [onFinish].
///
/// Pure presentation: no cubit or Firebase in here, so it works in Widgetbook and goldens. The app passes
/// [isSaving] and [hasError] from its own state if it saves elsewhere; the flow also tracks a running
/// [onFinish] itself.
class OnboardingFlow extends StatefulWidget {
  const OnboardingFlow({
    super.key,
    required this.steps,
    required this.onFinish,
    this.initialValues = const {},
    this.isSaving = false,
    this.hasError = false,
    this.onSkip,
    this.labels = const OnboardingLabels(),
  });

  final List<OnboardingStep> steps;

  /// Starting values for form steps, by their key.
  final Map<String, Object?> initialValues;

  /// Called with everything collected, keyed by [OnboardingFormStep.key]. A skipped step has no entry.
  /// Return `false` or throw to show an error; the user can then press Finish again.
  final FutureOr<Object?> Function(Map<String, Object?> values) onFinish;

  final bool isSaving;
  final bool hasError;

  /// Shows a "skip for now" button that leaves the whole flow, for a flow the user may do later. Not the same as
  /// [OnboardingStep.skippable], which skips one step. Nothing is added to the result map.
  final VoidCallback? onSkip;

  final OnboardingLabels labels;

  @override
  State<OnboardingFlow> createState() => _OnboardingFlowState();
}

class _OnboardingFlowState extends State<OnboardingFlow> {
  late final Map<String, Object?> _values = {...widget.initialValues};
  final _touched = <String>{};
  int _index = 0;
  bool _running = false;
  bool _failed = false;

  OnboardingStep get _step => widget.steps[_index];
  bool get _isLast => _index == widget.steps.length - 1;
  bool get _saving => _running || widget.isSaving;

  bool get _complete {
    final step = _step;
    return step is! OnboardingFormStep || step.isComplete(_values[step.key]);
  }

  void _go(int delta) => setState(() => _index = (_index + delta).clamp(0, widget.steps.length - 1));

  void _next() {
    if (!_complete || _saving) return;
    _isLast ? _finish() : _go(1);
  }

  void _skip() {
    if (_saving) return;
    final step = _step;
    if (step is OnboardingFormStep) {
      _values.remove(step.key);
      _touched.remove(step.key);
    }
    _isLast ? _finish() : _go(1);
  }

  Future<void> _finish() async {
    if (_running) return;
    setState(() {
      _running = true;
      _failed = false;
    });
    var ok = true;
    try {
      ok = await widget.onFinish(Map.unmodifiable({..._values})) != false;
    } catch (_) {
      ok = false;
    }
    if (!mounted) return;
    setState(() {
      _running = false;
      _failed = !ok;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final step = _step;
    final labels = widget.labels;
    final showError = _failed || widget.hasError;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (widget.onSkip case final onSkip?)
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    key: const Key('onboarding_skip_all'),
                    onPressed: _saving ? null : onSkip,
                    child: Text(labels.skipAll),
                  ),
                ),
              Expanded(
                child: LayoutBuilder(
                  // A scroll view has unbounded height, so centring needs a minimum height to centre in.
                  builder: (context, constraints) => SingleChildScrollView(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minHeight: constraints.maxHeight),
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (step is OnboardingInfoStep && step.image != null) ...[
                              step.image!,
                              const SizedBox(height: 24),
                            ],
                            Text(step.title, style: theme.textTheme.headlineSmall, textAlign: TextAlign.center),
                            if (_body(step) case final body?) ...[
                              const SizedBox(height: 12),
                              Text(body, style: theme.textTheme.bodyLarge, textAlign: TextAlign.center),
                            ],
                            if (step is OnboardingFormStep) ...[const SizedBox(height: 24), _form(step)],
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              _Dots(count: widget.steps.length, current: _index),
              const SizedBox(height: 24),
              if (showError)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    labels.error,
                    key: const Key('onboarding_error'),
                    textAlign: TextAlign.center,
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
                ),
              FilledButton(
                key: const Key('onboarding_next'),
                onPressed: _complete && !_saving ? _next : null,
                child: _saving && _isLast
                    ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                    : Text(_isLast ? labels.finish : labels.next),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Keeps the layout steady between the first page and the rest.
                  Visibility(
                    visible: _index > 0,
                    maintainSize: true,
                    maintainAnimation: true,
                    maintainState: true,
                    child: TextButton(
                      key: const Key('onboarding_back'),
                      onPressed: _saving ? null : () => _go(-1),
                      child: Text(labels.back),
                    ),
                  ),
                  Visibility(
                    visible: step.skippable,
                    maintainSize: true,
                    maintainAnimation: true,
                    maintainState: true,
                    child: TextButton(
                      key: const Key('onboarding_skip'),
                      onPressed: _saving ? null : _skip,
                      child: Text(labels.skip),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  String? _body(OnboardingStep step) => switch (step) {
    OnboardingInfoStep(:final body) => body,
    OnboardingFormStep(:final body) => body,
  };

  Widget _form(OnboardingFormStep step) {
    final value = _values[step.key];
    return KeyedSubtree(
      key: ValueKey('onboarding_step_${step.key}'),
      child: step.builder(
        context,
        OnboardingField(
          value: value,
          enabled: !_saving,
          errorText: _touched.contains(step.key) ? step.validator?.call(value) : null,
          onChanged: (newValue) => setState(() {
            _values[step.key] = newValue;
            _touched.add(step.key);
          }),
        ),
      ),
    );
  }
}

class _Dots extends StatelessWidget {
  const _Dots({required this.count, required this.current});

  final int count;
  final int current;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      key: const Key('onboarding_dots'),
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < count; i++)
          Container(
            width: 8,
            height: 8,
            margin: const EdgeInsets.symmetric(horizontal: 4),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: i == current ? scheme.primary : scheme.outlineVariant,
            ),
          ),
      ],
    );
  }
}
