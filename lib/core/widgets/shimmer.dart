import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// Shimmer loading effect: a soft highlight sweeps diagonally across every
/// placeholder shape below it, in sync across the whole area. Still (no
/// sweep) when the OS asks to reduce motion.
///
/// Placeholders inside ([Skeleton], [SkeletonTile] …) paint plain shapes;
/// this widget recolours them with the moving gradient.
class Shimmer extends StatefulWidget {
  const Shimmer({super.key, required this.child});
  final Widget child;

  /// Whether [context] is already under a [Shimmer] (placeholders then skip
  /// their own).
  static bool isActive(BuildContext context) => context.dependOnInheritedWidgetOfExactType<_ShimmerScope>() != null;

  /// Placeholder base colour (also what shapes paint under the sweep).
  static Color base(BuildContext context) => context.isDark ? const Color(0xFF22324F) : AppColors.divider;
  static Color highlight(BuildContext context) => context.isDark ? const Color(0xFF34486B) : const Color(0xFFF7F9FD);

  @override
  State<Shimmer> createState() => _ShimmerState();
}

class _ShimmerState extends State<Shimmer> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1500));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _c.stop();
    } else if (!_c.isAnimating) {
      _c.repeat();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final base = Shimmer.base(context), hi = Shimmer.highlight(context);
    final still = MediaQuery.disableAnimationsOf(context);
    return _ShimmerScope(
      child: still
          ? widget.child
          : AnimatedBuilder(
              animation: _c,
              child: widget.child,
              builder: (_, child) => ShaderMask(
                blendMode: BlendMode.srcATop,
                shaderCallback: (bounds) => LinearGradient(
                  begin: const Alignment(-1, -0.35),
                  end: const Alignment(1, 0.35),
                  colors: [base, hi, base],
                  stops: const [0.38, 0.5, 0.62],
                  transform: _Slide(_c.value),
                ).createShader(bounds),
                child: child,
              ),
            ),
    );
  }
}

/// Moves the gradient from off the left edge to off the right edge.
class _Slide extends GradientTransform {
  const _Slide(this.t);
  final double t;

  @override
  Matrix4 transform(Rect bounds, {TextDirection? textDirection}) => Matrix4.translationValues(bounds.width * (t * 2.4 - 1.2), 0, 0);
}

class _ShimmerScope extends InheritedWidget {
  const _ShimmerScope({required super.child});

  @override
  bool updateShouldNotify(_ShimmerScope old) => false;
}

/// A placeholder block. Shimmers on its own, or joins an enclosing [Shimmer].
class Skeleton extends StatelessWidget {
  const Skeleton({super.key, this.height = 16, this.width, this.radius = 10, this.circle = false});
  final double height;
  final double? width;
  final double radius;
  final bool circle;

  @override
  Widget build(BuildContext context) {
    final box = Container(
      height: height,
      width: circle ? height : width,
      decoration: BoxDecoration(
        color: Shimmer.base(context),
        shape: circle ? BoxShape.circle : BoxShape.rectangle,
        borderRadius: circle ? null : BorderRadius.circular(radius),
      ),
    );
    return Shimmer.isActive(context) ? box : Shimmer(child: box);
  }
}

/// Placeholder for a list row: icon circle, two text lines, amount.
class SkeletonTile extends StatelessWidget {
  const SkeletonTile({super.key, this.trailing = true});
  final bool trailing;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(children: [
          const Skeleton(height: 42, circle: true),
          const SizedBox(width: 12),
          Expanded(
            child: LayoutBuilder(
              builder: (_, box) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Skeleton(height: 13, width: box.maxWidth * 0.62, radius: 6),
                const SizedBox(height: 8),
                Skeleton(height: 10, width: box.maxWidth * 0.38, radius: 5),
              ]),
            ),
          ),
          if (trailing) ...[const SizedBox(width: 12), const Skeleton(height: 14, width: 64, radius: 6)],
        ]),
      );
}

/// Shimmering list of rows (transactions, notifications, members…), with
/// optional day headers like the Activity list.
class SkeletonList extends StatelessWidget {
  const SkeletonList({super.key, this.rows = 6, this.headers = true, this.trailing = true, this.padding = EdgeInsets.zero});
  final int rows;
  final bool headers;
  final bool trailing;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => Shimmer(
        child: _FitHeight(
          padding: padding,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            for (var i = 0; i < rows; i++) ...[
              if (headers && i % 3 == 0) const Padding(padding: EdgeInsets.fromLTRB(4, 16, 0, 6), child: Skeleton(height: 11, width: 90, radius: 5)),
              SkeletonTile(trailing: trailing),
            ],
          ]),
        ),
      );
}

/// Shimmering stack of cards (Upcoming, settings…).
class SkeletonCards extends StatelessWidget {
  const SkeletonCards({super.key, this.count = 3, this.height = 96, this.padding = EdgeInsets.zero});
  final int count;
  final double height;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => Shimmer(
        child: _FitHeight(
          padding: padding,
          child: Column(children: [
            for (var i = 0; i < count; i++) ...[
              if (i > 0) const SizedBox(height: 12),
              Skeleton(height: height, radius: 20),
            ],
          ]),
        ),
      );
}

/// Lays placeholders out at their natural height, clipped to the space
/// available (no overflow stripes on short screens); in an unbounded
/// parent (a sliver, a scroll view) it simply takes its natural height.
class _FitHeight extends StatelessWidget {
  const _FitHeight({required this.padding, required this.child});
  final EdgeInsetsGeometry padding;
  final Widget child;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (_, box) {
        final content = Padding(padding: padding, child: child);
        if (!box.hasBoundedHeight) return content;
        return ClipRect(
          child: OverflowBox(alignment: Alignment.topCenter, minHeight: 0, maxHeight: double.infinity, child: content),
        );
      });
}

/// Shimmering detail page: header card, two facts, then lines.
class SkeletonDetail extends StatelessWidget {
  const SkeletonDetail({super.key, this.padding = const EdgeInsets.all(20)});
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => Shimmer(
        child: SingleChildScrollView(
          physics: const NeverScrollableScrollPhysics(),
          padding: padding,
          child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Skeleton(height: 170, radius: 22),
            SizedBox(height: 14),
            Row(children: [
              Expanded(child: Skeleton(height: 64, radius: 16)),
              SizedBox(width: 10),
              Expanded(child: Skeleton(height: 64, radius: 16)),
            ]),
            SizedBox(height: 22),
            Skeleton(height: 12, width: 110, radius: 6),
            SizedBox(height: 12),
            Skeleton(height: 150, radius: 18),
            SizedBox(height: 22),
            Skeleton(height: 12, width: 140, radius: 6),
            SizedBox(height: 12),
            Skeleton(height: 110, radius: 18),
          ]),
        ),
      );
}
