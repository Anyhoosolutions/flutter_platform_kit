import 'package:anyhoo_design_system/anyhoo_design_system.dart';
import 'package:flutter/material.dart';
import 'package:widgetbook/widgetbook.dart';
import 'package:widgetbook_annotation/widgetbook_annotation.dart' as widgetbook;
import 'package:widgetbook_workspace/helpers/design_system_device_frame_wrapper.dart';

@widgetbook.UseCase(name: 'Shimmer', type: AnyhooShimmer, path: 'anyhoo_design_system/progress')
Widget buildAnyhooShimmer(BuildContext context) {
  final isLoading = context.knobs.boolean(label: 'Is loading', initialValue: true);
  final enabled = context.knobs.boolean(label: 'Animation enabled', initialValue: true);
  final rows = context.knobs.int.slider(label: 'Rows', initialValue: 4, min: 1, max: 8);

  return DesignSystemDeviceFrameWrapper.wrapInDeviceFrame(
    context,
    Scaffold(
      body: SafeArea(
        // One AnyhooShimmer for the whole page: every AnyhooShimmerLoading below shimmers in sync.
        child: AnyhooShimmer(
          enabled: enabled,
          child: ListView.separated(
            padding: const EdgeInsets.all(DesignTokens.spacingMd),
            itemCount: rows,
            separatorBuilder: (_, _) => const SizedBox(height: DesignTokens.spacingMd),
            itemBuilder: (context, index) => _Row(isLoading: isLoading, index: index),
          ),
        ),
      ),
    ),
  );
}

class _Row extends StatelessWidget {
  const _Row({required this.isLoading, required this.index});

  final bool isLoading;
  final int index;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        AnyhooShimmerLoading(
          isLoading: isLoading,
          child: isLoading
              ? const _Block(width: 56, height: 56, radius: 28)
              : CircleAvatar(radius: 28, child: Text('${index + 1}')),
        ),
        const SizedBox(width: DesignTokens.spacingMd),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AnyhooShimmerLoading(
                isLoading: isLoading,
                child: isLoading
                    ? const _Block(width: double.infinity, height: 16)
                    : Text('Row ${index + 1}', style: Theme.of(context).textTheme.titleMedium),
              ),
              const SizedBox(height: DesignTokens.spacingSm),
              AnyhooShimmerLoading(
                isLoading: isLoading,
                child: isLoading
                    ? const _Block(width: 160, height: 12)
                    : Text('Loaded content', style: Theme.of(context).textTheme.bodySmall),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// A flat grey block. The shimmer gradient is painted over its alpha, so the colour only needs to be opaque.
class _Block extends StatelessWidget {
  const _Block({required this.width, required this.height, this.radius = 4});

  final double width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(color: Colors.grey, borderRadius: BorderRadius.circular(radius)),
    );
  }
}
