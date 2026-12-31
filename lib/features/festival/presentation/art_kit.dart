import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../domain/festival.dart';

const tau = math.pi * 2;

/// Drawing context for one festival scene.
///
/// [stage] is the square where the main illustration goes (upper middle of
/// the splash, right side of the dashboard header); ambient effects (stars,
/// snow, glows) use the whole [size]. [t] loops 0→1; use whole-number speeds
/// so animations loop without a jump.
class Art {
  Art(this.c, this.size, this.stage, this.t, this.p, {required this.compact, required this.year});
  final Canvas c;
  final Size size;
  final Rect stage;
  final double t;
  final FestivalPalette p;
  final bool compact;
  final int year;

  double get w => size.width;
  double get h => size.height;

  /// Point inside the stage (0..1, 0..1).
  Offset at(double x, double y) => Offset(stage.left + x * stage.width, stage.top + y * stage.height);

  /// Length relative to the stage.
  double s(double v) => v * stage.width;

  /// -1..1 oscillation.
  double wave(int speed, [double phase = 0]) => math.sin((t * speed + phase) * tau);

  /// 0..1 saw-tooth.
  double loop(int speed, [double phase = 0]) => (t * speed + phase) % 1;

  static Paint fill(Color color) => Paint()..color = color;
  static Paint line(Color color, double width) => Paint()
    ..color = color
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  // ------------------------------------------------------------ ambient

  void background() {
    final r = Offset.zero & size;
    c.drawRect(r, Paint()..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [p.top, p.bottom]).createShader(r));
  }

  void glow(Offset o, double r, Color color, [double alpha = 0.5]) => c.drawCircle(
        o,
        r,
        Paint()..shader = RadialGradient(colors: [color.withValues(alpha: alpha), color.withValues(alpha: 0)]).createShader(Rect.fromCircle(center: o, radius: r)),
      );

  /// Twinkling stars over the top [band] of the area.
  void stars(int n, Color color, {double band = 0.6, int seed = 7}) {
    final paint = Paint();
    for (var i = 0; i < n; i++) {
      final x = _rnd(i, seed) * w, y = _rnd(i, seed + 3) * h * band;
      final tw = 0.35 + 0.65 * (0.5 + 0.5 * wave(2 + i % 3, _rnd(i, seed + 5)));
      paint.color = color.withValues(alpha: tw * 0.9);
      c.drawCircle(Offset(x, y), 0.6 + _rnd(i, seed + 9) * 1.4, paint);
    }
  }

  /// Small shapes drifting down (snow, petals, confetti) or up (sparks).
  void drift(int n, List<Color> colors, {bool up = false, double sizeMin = 1.5, double sizeMax = 4, int seed = 11, bool squares = false}) {
    final paint = Paint();
    for (var i = 0; i < n; i++) {
      final speed = 1 + i % 3;
      final pr = loop(speed, _rnd(i, seed));
      final x = _rnd(i, seed + 2) * w + 10 * wave(2, _rnd(i, seed + 4));
      final y = up ? h * (1.05 - pr * 1.1) : h * (-0.05 + pr * 1.1);
      final fade = (1 - (pr - 0.5).abs() * 1.6).clamp(0.0, 1.0);
      paint.color = colors[i % colors.length].withValues(alpha: 0.85 * fade);
      final r = sizeMin + _rnd(i, seed + 6) * (sizeMax - sizeMin);
      if (squares) {
        c.save();
        c.translate(x, y);
        c.rotate(pr * tau * 2 + i);
        c.drawRect(Rect.fromCenter(center: Offset.zero, width: r * 2, height: r * 1.2), paint);
        c.restore();
      } else {
        c.drawCircle(Offset(x, y), r, paint);
      }
    }
  }

  static double _rnd(int i, int seed) {
    final v = math.sin(i * 127.1 + seed * 311.7) * 43758.5453;
    return v - v.floorToDouble();
  }

  double rnd(int i, [int seed = 1]) => _rnd(i, seed);

  // ---------------------------------------------------------- primitives

  /// Flame that flickers; [o] is its base.
  void flame(Offset o, double height, {Color outer = const Color(0xFFFF8F00), Color inner = const Color(0xFFFFF59D), double phase = 0}) {
    final hh = height * (1 + 0.08 * wave(5, phase));
    final sway = height * 0.08 * wave(3, phase + 0.3);
    Path f(double k) => Path()
      ..moveTo(o.dx, o.dy)
      ..cubicTo(o.dx - hh * 0.38 * k, o.dy - hh * 0.3 * k, o.dx - hh * 0.12 * k + sway, o.dy - hh * 0.75 * k, o.dx + sway, o.dy - hh * k)
      ..cubicTo(o.dx + hh * 0.12 * k + sway, o.dy - hh * 0.75 * k, o.dx + hh * 0.38 * k, o.dy - hh * 0.3 * k, o.dx, o.dy);
    glow(o.translate(0, -hh * 0.5), hh * 1.6, outer, 0.45);
    c.drawPath(f(1), fill(outer));
    c.drawPath(f(0.6), fill(inner));
  }

  /// Clay lamp (agal vilakku / diya) centred on [o].
  void diya(Offset o, double width, {Color clay = const Color(0xFFB5541C), double phase = 0, bool lit = true}) {
    final bowl = Path()
      ..moveTo(o.dx - width / 2, o.dy)
      ..quadraticBezierTo(o.dx, o.dy + width * 0.55, o.dx + width / 2, o.dy)
      ..quadraticBezierTo(o.dx + width * 0.62, o.dy - width * 0.12, o.dx + width * 0.5, o.dy - width * 0.05)
      ..lineTo(o.dx - width / 2, o.dy)
      ..close();
    c.drawPath(bowl, fill(clay));
    c.drawOval(Rect.fromCenter(center: o, width: width, height: width * 0.16), fill(Color.lerp(clay, Colors.black, 0.25)!));
    c.drawOval(Rect.fromCenter(center: o, width: width * 0.8, height: width * 0.09), fill(const Color(0xFFFFD54F)));
    if (lit) flame(o.translate(width * 0.22, -width * 0.02), width * 0.6, phase: phase);
  }

  /// Dotted kolam / rangoli rosette.
  void kolam(Offset o, double r, Color color, {int petals = 8, double stroke = 1.6}) {
    final pen = line(color, stroke);
    for (var i = 0; i < petals; i++) {
      final a = i * tau / petals;
      final tip = o + Offset(math.cos(a), math.sin(a)) * r;
      final l = o + Offset(math.cos(a - 0.35), math.sin(a - 0.35)) * r * 0.55;
      final rr = o + Offset(math.cos(a + 0.35), math.sin(a + 0.35)) * r * 0.55;
      c.drawPath(
          Path()
            ..moveTo(o.dx, o.dy)
            ..quadraticBezierTo(l.dx, l.dy, tip.dx, tip.dy)
            ..quadraticBezierTo(rr.dx, rr.dy, o.dx, o.dy),
          pen);
      c.drawCircle(o + Offset(math.cos(a + tau / petals / 2), math.sin(a + tau / petals / 2)) * r * 0.82, stroke * 1.1, fill(color));
    }
    c.drawCircle(o, r * 0.16, pen);
    c.drawCircle(o, r, line(color.withValues(alpha: color.a * 0.5), stroke * 0.7));
  }

  /// Sun with rays that slowly turn.
  void sun(Offset o, double r, Color color, {int rays = 12, bool spin = true}) {
    glow(o, r * 3.2, color, 0.5);
    final pen = line(color.withValues(alpha: 0.85), r * 0.12);
    final rot = spin ? t * tau / rays * 2 : 0.0;
    for (var i = 0; i < rays; i++) {
      final a = i * tau / rays + rot;
      final d = Offset(math.cos(a), math.sin(a));
      c.drawLine(o + d * r * 1.25, o + d * r * (i.isEven ? 1.75 : 1.5), pen);
    }
    c.drawCircle(o, r, fill(color));
  }

  /// Crescent moon opening towards [open] (radians).
  void crescent(Offset o, double r, Color color, {double open = -0.5, double thickness = 0.62}) {
    final cut = o + Offset(math.cos(open), math.sin(open)) * r * (1 - thickness) * 1.1;
    final path = Path.combine(
      PathOperation.difference,
      Path()..addOval(Rect.fromCircle(center: o, radius: r)),
      Path()..addOval(Rect.fromCircle(center: cut, radius: r * 0.86)),
    );
    glow(o, r * 2.4, color, 0.3);
    c.drawPath(path, fill(color));
  }

  /// Five-pointed (or n-pointed) star.
  void star(Offset o, double r, Color color, {int points = 5, double inner = 0.45, double rot = -math.pi / 2}) {
    final path = Path();
    for (var i = 0; i < points * 2; i++) {
      final a = rot + i * math.pi / points;
      final q = o + Offset(math.cos(a), math.sin(a)) * (i.isEven ? r : r * inner);
      i == 0 ? path.moveTo(q.dx, q.dy) : path.lineTo(q.dx, q.dy);
    }
    c.drawPath(path..close(), fill(color));
  }

  /// Hanging lantern (fanoos) whose top is at [top].
  void lantern(Offset top, double hgt, Color metal, Color light, {double phase = 0}) {
    final sway = hgt * 0.06 * wave(2, phase);
    final o = top.translate(sway, 0);
    final ww = hgt * 0.46;
    c.drawLine(Offset(top.dx, top.dy - hgt * 0.8), o, line(metal, hgt * 0.02));
    glow(o.translate(0, hgt * 0.55), hgt * 1.0, light, 0.4 + 0.1 * wave(4, phase));
    c.drawPath(
        Path()
          ..moveTo(o.dx, o.dy)
          ..lineTo(o.dx - ww * 0.3, o.dy + hgt * 0.16)
          ..lineTo(o.dx + ww * 0.3, o.dy + hgt * 0.16)
          ..close(),
        fill(metal));
    final body = Path()
      ..moveTo(o.dx - ww * 0.3, o.dy + hgt * 0.16)
      ..quadraticBezierTo(o.dx - ww * 0.75, o.dy + hgt * 0.5, o.dx - ww * 0.32, o.dy + hgt * 0.86)
      ..lineTo(o.dx + ww * 0.32, o.dy + hgt * 0.86)
      ..quadraticBezierTo(o.dx + ww * 0.75, o.dy + hgt * 0.5, o.dx + ww * 0.3, o.dy + hgt * 0.16)
      ..close();
    c.drawPath(body, fill(light.withValues(alpha: 0.9)));
    c.drawPath(body, line(metal, hgt * 0.035));
    c.drawLine(Offset(o.dx, o.dy + hgt * 0.16), Offset(o.dx, o.dy + hgt * 0.86), line(metal, hgt * 0.025));
    c.drawRect(Rect.fromCenter(center: o.translate(0, hgt * 0.9), width: ww * 0.8, height: hgt * 0.07), fill(metal));
    c.drawPath(
        Path()
          ..moveTo(o.dx - ww * 0.2, o.dy + hgt * 0.93)
          ..lineTo(o.dx, o.dy + hgt * 1.08)
          ..lineTo(o.dx + ww * 0.2, o.dy + hgt * 0.93)
          ..close(),
        fill(metal));
  }

  /// Firework burst; [life] 0..1 (grows, then fades).
  void firework(Offset o, double r, double life, Color color, {int rays = 14}) {
    if (life <= 0 || life >= 1) return;
    final grow = Curves.easeOutCubic.transform(life);
    final fade = (1 - life * life).clamp(0.0, 1.0);
    final pen = line(color.withValues(alpha: fade), math.max(1.2, r * 0.035));
    for (var i = 0; i < rays; i++) {
      final a = i * tau / rays + (rays.isEven ? 0.2 : 0);
      final d = Offset(math.cos(a), math.sin(a));
      c.drawLine(o + d * r * grow * 0.45, o + d * r * grow, pen);
      c.drawCircle(o + d * r * grow * 1.08 + Offset(0, r * 0.15 * life * life), math.max(1, r * 0.03), fill(color.withValues(alpha: fade)));
    }
    glow(o, r * grow * 0.9, color, 0.25 * fade);
  }

  /// Many-petalled flower (marigold / lotus from above).
  void flower(Offset o, double r, Color petal, Color centre, {int petals = 10, double rot = 0}) {
    for (var ring = 0; ring < 2; ring++) {
      final rr = r * (ring == 0 ? 1 : 0.62);
      for (var i = 0; i < petals; i++) {
        final a = rot + i * tau / petals + ring * math.pi / petals;
        c.save();
        c.translate(o.dx, o.dy);
        c.rotate(a);
        c.drawOval(Rect.fromLTWH(rr * 0.25, -rr * 0.2, rr * 0.75, rr * 0.4), fill(ring == 0 ? petal : Color.lerp(petal, Colors.white, 0.25)!));
        c.restore();
      }
    }
    c.drawCircle(o, r * 0.24, fill(centre));
  }

  /// Pointed leaf from [a] to [b].
  void leaf(Offset a, Offset b, Color color, {double fat = 0.28}) {
    final d = b - a, n = Offset(-d.dy, d.dx) * fat, mid = a + d * 0.5;
    c.drawPath(
        Path()
          ..moveTo(a.dx, a.dy)
          ..quadraticBezierTo(mid.dx + n.dx, mid.dy + n.dy, b.dx, b.dy)
          ..quadraticBezierTo(mid.dx - n.dx, mid.dy - n.dy, a.dx, a.dy),
        fill(color));
    c.drawLine(a, b, line(Color.lerp(color, Colors.black, 0.25)!, math.max(0.8, d.distance * 0.03)));
  }

  /// String of mango leaves (thoranam) hung between [a] and [b].
  void toran(Offset a, Offset b, Color leafColor, {int n = 9, Color thread = const Color(0xFFFFC107)}) {
    final sag = (b.dx - a.dx) * 0.06;
    final path = Path()
      ..moveTo(a.dx, a.dy)
      ..quadraticBezierTo((a.dx + b.dx) / 2, a.dy + sag * 2, b.dx, b.dy);
    c.drawPath(path, line(thread, 2));
    final m = path.computeMetrics().first;
    for (var i = 0; i < n; i++) {
      final q = m.getTangentForOffset(m.length * (i + 0.5) / n)!.position;
      final len = (b.dx - a.dx) / n * 1.25;
      final sway = len * 0.08 * wave(2, i * 0.13);
      leaf(q, q.translate(sway, len), i.isEven ? leafColor : Color.lerp(leafColor, Colors.yellow, 0.25)!, fat: 0.22);
    }
  }

  /// Text drawn inside the artwork (year numerals).
  void text(String s, Offset centre, double fontSize, Color color, {FontWeight weight = FontWeight.w900, double spacing = 0, List<Shadow>? shadows}) {
    final tp = TextPainter(
      text: TextSpan(text: s, style: TextStyle(fontFamily: 'Roboto', fontSize: fontSize, fontWeight: weight, color: color, letterSpacing: spacing, shadows: shadows, height: 1)),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(c, centre - Offset(tp.width / 2, tp.height / 2));
  }

  /// Ground / hill silhouette across the full width, top at [y] (px).
  void hill(double y, Color color, {double bump = 0.08, double shift = 0.5}) {
    c.drawPath(
        Path()
          ..moveTo(0, h)
          ..lineTo(0, y + h * bump * 0.6)
          ..quadraticBezierTo(w * shift, y - h * bump, w, y + h * bump * 0.4)
          ..lineTo(w, h)
          ..close(),
        fill(color));
  }

  /// Flowing water band with moving ripples.
  void water(double y, double height, Color color, Color ripple) {
    c.drawRect(Rect.fromLTWH(0, y, w, height), fill(color));
    final pen = line(ripple, 1.4);
    for (var i = 0; i < 5; i++) {
      final yy = y + height * (0.15 + i * 0.18);
      final path = Path();
      for (var x = -20.0; x <= w + 20; x += 20) {
        final dy = 3 * math.sin((x / 46) + (t * tau * (i.isEven ? 2 : 3)) + i);
        x == -20 ? path.moveTo(x, yy + dy) : path.lineTo(x, yy + dy);
      }
      c.drawPath(path, pen);
    }
  }
}

/// A scene draws one festival's artwork.
typedef Scene = void Function(Art a);
