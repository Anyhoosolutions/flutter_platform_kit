import 'package:anyhoo_design_system/anyhoo_design_system.dart';
import 'package:flutter/material.dart';

/// Wraps a subtree so that [AnyhooShimmerLoading] descendants shimmer in sync.
///
/// One animation runs here and every [AnyhooShimmerLoading] below paints the same moving gradient, using
/// [ShimmerColors] from the theme. Use it around a whole page or section, then wrap each placeholder in
/// [AnyhooShimmerLoading]. For a single standalone placeholder block, use [AnyhooSkeleton] instead.
///
/// Set [enabled] to false to stop the animation, for example when the content has loaded.
class AnyhooShimmer extends StatefulWidget {
  const AnyhooShimmer({super.key, this.child, this.enabled = true});

  final Widget? child;
  final bool enabled;

  /// The closest [AnyhooShimmer] state above [context], or null.
  static AnyhooShimmerState? of(BuildContext context) => context.findAncestorStateOfType<AnyhooShimmerState>();

  @override
  State<AnyhooShimmer> createState() => AnyhooShimmerState();
}

class AnyhooShimmerState extends State<AnyhooShimmer> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController.unbounded(vsync: this);
    if (widget.enabled) _start();
  }

  void _start() => _controller.repeat(min: -0.5, max: 1.5, period: const Duration(milliseconds: 1000));

  @override
  void didUpdateWidget(AnyhooShimmer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.enabled != oldWidget.enabled) {
      widget.enabled ? _start() : _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Notifies on every animation tick. [AnyhooShimmerLoading] listens to this.
  Listenable get changes => _controller;

  /// Whether the shimmer area has been laid out.
  bool get isSized => (context.findRenderObject() as RenderBox?)?.hasSize ?? false;

  Size get size => (context.findRenderObject()! as RenderBox).size;

  /// The current gradient, built from the theme's [ShimmerColors].
  LinearGradient get gradient {
    final colors = context.shimmer;
    return LinearGradient(
      colors: [colors.baseColor, colors.highlightColor, colors.baseColor],
      stops: const [0.1, 0.3, 0.4],
      begin: const Alignment(-1.0, -0.3),
      end: const Alignment(1.0, 0.3),
      transform: _SlidingGradientTransform(_controller.value),
    );
  }

  /// Position of [descendant] inside the shimmer area.
  Offset offsetOf(RenderBox descendant) =>
      descendant.localToGlobal(Offset.zero, ancestor: context.findRenderObject() as RenderBox?);

  @override
  Widget build(BuildContext context) => widget.child ?? const SizedBox();
}

/// Paints the nearest [AnyhooShimmer]'s gradient over [child] while [isLoading].
///
/// Without an [AnyhooShimmer] above it, [child] is shown as is, so it is safe to use in a tree that may not shimmer.
class AnyhooShimmerLoading extends StatefulWidget {
  const AnyhooShimmerLoading({super.key, required this.isLoading, required this.child});

  final bool isLoading;
  final Widget child;

  @override
  State<AnyhooShimmerLoading> createState() => _AnyhooShimmerLoadingState();
}

class _AnyhooShimmerLoadingState extends State<AnyhooShimmerLoading> {
  Listenable? _changes;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _changes?.removeListener(_onTick);
    _changes = AnyhooShimmer.of(context)?.changes;
    _changes?.addListener(_onTick);
  }

  @override
  void dispose() {
    _changes?.removeListener(_onTick);
    super.dispose();
  }

  void _onTick() {
    if (widget.isLoading && mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final shimmer = AnyhooShimmer.of(context);
    if (!widget.isLoading || shimmer == null) return widget.child;
    if (!shimmer.isSized) return const SizedBox();

    final renderObject = context.findRenderObject();
    if (renderObject is! RenderBox) return const SizedBox();

    final size = shimmer.size;
    final offset = shimmer.offsetOf(renderObject);
    final gradient = shimmer.gradient;

    return ShaderMask(
      blendMode: BlendMode.srcATop,
      shaderCallback: (bounds) => gradient.createShader(Rect.fromLTWH(-offset.dx, -offset.dy, size.width, size.height)),
      child: widget.child,
    );
  }
}

class _SlidingGradientTransform extends GradientTransform {
  const _SlidingGradientTransform(this.slidePercent);

  final double slidePercent;

  @override
  Matrix4? transform(Rect bounds, {TextDirection? textDirection}) =>
      Matrix4.translationValues(bounds.width * slidePercent, 0.0, 0.0);
}
