import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/brand_backdrop.dart';
import '../../../core/widgets/common.dart';

/// Launch screen that continues the native splash as one screen: the logo
/// starts centred on navy, like the system splash, then glides up while
/// the aurora backdrop, orbit rings, wordmark and loader animate in.
/// Motion stops when the OS asks to reduce it.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  /// Where the logo settles (fraction of the screen height); the app-lock
  /// screen uses the same spot so unlocking doesn't jump.
  static const logoCenter = 0.40;
  static const logoSize = 104.0;

  /// Close to the system splash icon, so the hand-over isn't noticeable.
  static const _startSize = 140.0;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with TickerProviderStateMixin {
  /// One-shot entrance: logo glide, then backdrop, text and footer.
  late final _intro = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600));

  /// Continuous drift / rotation of the backdrop and orbits.
  late final _loop = AnimationController(vsync: this, duration: const Duration(seconds: 14));

  /// Ripple pulse from the logo, and the loader sweep.
  late final _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 2400));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _intro.value = 1;
      _loop.stop();
      _pulse.stop();
    } else {
      if (!_intro.isAnimating && _intro.value == 0) _intro.forward();
      if (!_loop.isAnimating) _loop.repeat();
      if (!_pulse.isAnimating) _pulse.repeat();
    }
  }

  @override
  void dispose() {
    _intro.dispose();
    _loop.dispose();
    _pulse.dispose();
    super.dispose();
  }

  Animation<double> _phase(double begin, double end, [Curve curve = Curves.easeOutCubic]) =>
      CurvedAnimation(parent: _intro, curve: Interval(begin, end, curve: curve));

  @override
  Widget build(BuildContext context) {
    final move = _phase(0.05, 0.45, Curves.easeInOutCubic);
    final bg = _phase(0.15, 0.6, Curves.easeOut);
    final title = _phase(0.4, 0.75);
    final tagline = _phase(0.5, 0.88);
    final footer = _phase(0.65, 1);
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Scaffold(
      backgroundColor: AppColors.navy,
      body: LayoutBuilder(builder: (context, box) {
        final w = box.maxWidth, h = box.maxHeight;
        final endY = h * SplashScreen.logoCenter;
        return Stack(fit: StackFit.expand, children: [
          // Backdrop fades in over the native-splash navy.
          FadeTransition(opacity: bg, child: RepaintBoundary(child: CustomPaint(painter: AuroraPainter(_loop)))),
          // Orbit rings and ripples around where the logo settles.
          Positioned(
            left: w / 2 - 140,
            top: endY - 140,
            width: 280,
            height: 280,
            child: FadeTransition(
              opacity: bg,
              child: RepaintBoundary(child: CustomPaint(painter: _OrbitPainter(_loop, _pulse))),
            ),
          ),
          // The logo: from the centre (where the system splash showed it) to its spot.
          AnimatedBuilder(
            animation: move,
            builder: (_, child) {
              final t = move.value;
              const start = SplashScreen._startSize;
              final cy = lerpDouble(h / 2, endY, t)!;
              // Scaled, not resized: the logo image is decoded once at the
              // start size (resizing re-decoded it every frame → blank tile).
              return Positioned(
                left: w / 2 - start / 2,
                top: cy - start / 2,
                width: start,
                height: start,
                child: Transform.scale(
                  scale: lerpDouble(1, SplashScreen.logoSize / start, t)!,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(start * 0.24),
                      boxShadow: [BoxShadow(color: AppColors.blue.withValues(alpha: 0.55 * t), blurRadius: 70, spreadRadius: 8)],
                    ),
                    child: child,
                  ),
                ),
              );
            },
            child: const AppLogo(size: SplashScreen._startSize, shadow: false),
          ),
          // Wordmark and tagline under the settled logo.
          Positioned(
            left: 24,
            right: 24,
            top: endY + 120,
            child: Column(children: [
              _SlideFade(
                animation: title,
                child: Text.rich(
                  const TextSpan(children: [
                    TextSpan(text: 'Smart'),
                    TextSpan(text: 'Spend', style: TextStyle(color: AppColors.mint)),
                  ]),
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                        color: Colors.white,
                        fontSize: 34,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.8,
                      ),
                ),
              ),
              const SizedBox(height: 4),
              _SlideFade(
                animation: tagline,
                child: Column(children: [
                  AnimatedBuilder(
                    animation: tagline,
                    builder: (_, __) => Text(
                      'TRACKER',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.65),
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 2 + 4 * tagline.value,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text('Your money, understood automatically',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white.withValues(alpha: 0.75), fontSize: 13.5, fontWeight: FontWeight.w500)),
                ]),
              ),
            ]),
          ),
          // Loader and trust line.
          Positioned(
            left: 0,
            right: 0,
            bottom: bottomInset + 22,
            child: FadeTransition(
              opacity: footer,
              child: Column(children: [
                _ShimmerBar(animation: _pulse),
                const SizedBox(height: 18),
                Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Icon(Icons.lock_rounded, size: 13, color: Colors.white.withValues(alpha: 0.55)),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text('Private  •  Secure  •  Automatic',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: Colors.white.withValues(alpha: 0.55), fontSize: 11.5, fontWeight: FontWeight.w600, letterSpacing: 0.4)),
                  ),
                ]),
              ]),
            ),
          ),
        ]);
      }),
    );
  }
}

class _SlideFade extends StatelessWidget {
  const _SlideFade({required this.animation, required this.child});
  final Animation<double> animation;
  final Widget child;

  @override
  Widget build(BuildContext context) => FadeTransition(
        opacity: animation,
        child: SlideTransition(
          position: Tween(begin: const Offset(0, 0.35), end: Offset.zero).animate(animation),
          child: child,
        ),
      );
}

/// Slim indeterminate loader: a mint highlight sweeping across a glass track.
class _ShimmerBar extends StatelessWidget {
  const _ShimmerBar({required this.animation});
  final Animation<double> animation;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 120,
        height: 4,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: AnimatedBuilder(
            animation: animation,
            builder: (_, __) => CustomPaint(painter: _ShimmerPainter(animation.value)),
          ),
        ),
      );
}

class _ShimmerPainter extends CustomPainter {
  _ShimmerPainter(this.t);
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = Colors.white.withValues(alpha: 0.14));
    final w = size.width * 0.45;
    final x = -w + (size.width + w) * Curves.easeInOut.transform(t);
    final rect = Rect.fromLTWH(x, 0, w, size.height);
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(colors: [
          AppColors.mint.withValues(alpha: 0),
          AppColors.mint,
          AppColors.mint.withValues(alpha: 0),
        ]).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(_ShimmerPainter old) => old.t != t;
}

/// Ripples expanding from the logo plus two tilted orbit rings with coins.
class _OrbitPainter extends CustomPainter {
  _OrbitPainter(this.loop, this.pulse) : super(repaint: Listenable.merge([loop, pulse]));
  final Animation<double> loop;
  final Animation<double> pulse;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final maxR = size.width / 2;

    // Two staggered ripples.
    for (final offset in const [0.0, 0.5]) {
      final p = (pulse.value + offset) % 1;
      final r = 56 + (maxR - 56) * Curves.easeOut.transform(p);
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..color = Colors.white.withValues(alpha: 0.28 * (1 - p)),
      );
    }

    final a = loop.value * 2 * math.pi;
    void orbit({required double rx, required double ry, required double tilt, required double speed, required List<(double, Color, double)> coins}) {
      canvas.save();
      canvas.translate(c.dx, c.dy);
      canvas.rotate(tilt);
      final oval = Rect.fromCenter(center: Offset.zero, width: rx * 2, height: ry * 2);
      canvas.drawOval(
        oval,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = Colors.white.withValues(alpha: 0.16),
      );
      for (final (phase, color, radius) in coins) {
        final ang = a * speed + phase;
        final p = Offset(rx * math.cos(ang), ry * math.sin(ang));
        canvas.drawCircle(p, radius + 4, Paint()..color = color.withValues(alpha: 0.18));
        canvas.drawCircle(p, radius, Paint()..color = color);
      }
      canvas.restore();
    }

    orbit(rx: 118, ry: 44, tilt: -0.42, speed: 1, coins: [(0, AppColors.mint, 4.5), (math.pi, const Color(0xFFFFC46B), 3.5)]);
    orbit(rx: 100, ry: 34, tilt: 0.55, speed: -1.4, coins: [(1.2, Colors.white, 3), (4.0, const Color(0xFF7CB8FF), 3.5)]);
  }

  @override
  bool shouldRepaint(_OrbitPainter old) => false;
}
