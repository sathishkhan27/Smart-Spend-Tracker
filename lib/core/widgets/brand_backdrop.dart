import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Brand backdrop shared by the splash and the app-lock screen: navy→blue
/// gradient with drifting aurora glows, a dot grid and rising sparkles.
/// Animates on its own; still when the OS asks to reduce motion.
class BrandBackdrop extends StatefulWidget {
  const BrandBackdrop({super.key});

  @override
  State<BrandBackdrop> createState() => _BrandBackdropState();
}

class _BrandBackdropState extends State<BrandBackdrop> with SingleTickerProviderStateMixin {
  late final _loop = AnimationController(vsync: this, duration: const Duration(seconds: 14));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _loop.stop();
    } else if (!_loop.isAnimating) {
      _loop.repeat();
    }
  }

  @override
  void dispose() {
    _loop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(child: CustomPaint(painter: AuroraPainter(_loop), size: Size.infinite));
}

/// Navy→blue gradient with drifting aurora glows, a fine dot grid and
/// sparkles that float upwards.
class AuroraPainter extends CustomPainter {
  AuroraPainter(this.t) : super(repaint: t);
  final Animation<double> t;

  static const _violet = Color(0xFF7C5CFF);
  static const _cyan = Color(0xFF00C2FF);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final a = t.value * 2 * math.pi;
    final rect = Offset.zero & size;

    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0B1A33), AppColors.navy, Color(0xFF1C3F86), Color(0xFF2A5FCB)],
          stops: [0, 0.35, 0.75, 1],
        ).createShader(rect),
    );

    void glow(Offset c, double r, Color color, double alpha) => canvas.drawCircle(
          c,
          r,
          Paint()..shader = RadialGradient(colors: [color.withValues(alpha: alpha), color.withValues(alpha: 0)]).createShader(Rect.fromCircle(center: c, radius: r)),
        );
    final u = math.min(w, h);
    glow(Offset(w * (0.85 + 0.08 * math.cos(a)), h * (0.12 + 0.05 * math.sin(a))), u * 0.75, AppColors.blue, 0.55);
    glow(Offset(w * (0.1 + 0.08 * math.sin(a + 1)), h * (0.32 + 0.06 * math.cos(a))), u * 0.6, _violet, 0.32);
    glow(Offset(w * (0.25 + 0.1 * math.cos(a + 2)), h * (0.9 + 0.04 * math.sin(a * 2))), u * 0.7, AppColors.mint, 0.22);
    glow(Offset(w * (0.95 + 0.05 * math.sin(a + 3)), h * (0.78 + 0.05 * math.cos(a + 1))), u * 0.5, _cyan, 0.2);

    // Fine dot grid, brighter near the top.
    final dot = Paint();
    const gap = 22.0;
    for (var y = gap / 2; y < h * 0.55; y += gap) {
      final fade = 1 - y / (h * 0.55);
      dot.color = Colors.white.withValues(alpha: 0.06 * fade);
      for (var x = gap / 2; x < w; x += gap) {
        canvas.drawCircle(Offset(x, y), 0.9, dot);
      }
    }

    // Sparkles rising slowly (deterministic positions, looped).
    final sparkle = Paint();
    for (var i = 0; i < 26; i++) {
      final seed = (i * 7919) % 1000 / 1000;
      final speed = 0.6 + (i % 5) * 0.15;
      final p = (t.value * speed + seed) % 1;
      final x = w * ((i * 37 % 100) / 100) + 8 * math.sin(a * 2 + i);
      final y = h * (1.05 - p * 1.1);
      final twinkle = 0.25 + 0.5 * (0.5 + 0.5 * math.sin(a * 3 + i));
      sparkle.color = (i % 4 == 0 ? AppColors.mint : Colors.white).withValues(alpha: twinkle * (1 - (p - 0.5).abs() * 1.4).clamp(0, 1));
      canvas.drawCircle(Offset(x, y), 1 + (i % 3) * 0.6, sparkle);
    }
  }

  @override
  bool shouldRepaint(AuroraPainter old) => false;
}

