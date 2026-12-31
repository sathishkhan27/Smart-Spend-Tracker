// Festival artwork — Indian (continued), Islamic, Christian and
// international festivals.
import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'art_kit.dart';
import 'scenes_a.dart' show compactCount;

const _gold = Color(0xFFFFC107);
const _white = Colors.white;

void onam(Art a) {
  final c = a.c, s = a.s(1), o = a.at(0.5, 0.48);
  // Pookalam: rings of flower petals.
  const rings = [
    (0.42, 22, Color(0xFFFF7043)),
    (0.34, 18, Color(0xFFFFEB3B)),
    (0.26, 14, Color(0xFFAB47BC)),
    (0.18, 10, Color(0xFFFFFFFF)),
    (0.1, 8, Color(0xFFE53935)),
  ];
  c.drawCircle(o, s * 0.46, Art.fill(const Color(0xFF2E7D32)));
  for (final (i, (r, n, col)) in rings.indexed) {
    final rot = a.t * tau / n * (i.isEven ? 1 : -1);
    for (var k = 0; k < n; k++) {
      final ang = k * tau / n + rot;
      c.save();
      c.translate(o.dx, o.dy);
      c.rotate(ang);
      c.drawOval(Rect.fromLTWH(s * (r - 0.085), -s * 0.035, s * 0.09, s * 0.07), Art.fill(col));
      c.restore();
    }
  }
  c.drawCircle(o, s * 0.05, Art.fill(_gold));
  a.diya(o.translate(0, -s * 0.01), s * 0.08, clay: const Color(0xFFC9A227));
  // Snake boat on the backwaters.
  final y = a.at(0, 0.97).dy;
  a.water(y - s * 0.02, a.h - y + s * 0.02, const Color(0xFF26A69A), _white.withValues(alpha: 0.5));
  final bx = a.at(-0.3 + a.loop(1) * 1.6, 0).dx, by = y + s * 0.03;
  c.drawPath(
      Path()
        ..moveTo(bx - s * 0.36, by)
        ..quadraticBezierTo(bx, by + s * 0.07, bx + s * 0.3, by)
        ..quadraticBezierTo(bx + s * 0.4, by - s * 0.04, bx + s * 0.4, by - s * 0.16)
        ..quadraticBezierTo(bx + s * 0.34, by - s * 0.04, bx + s * 0.28, by - s * 0.02)
        ..lineTo(bx - s * 0.36, by - s * 0.02)
        ..close(),
      Art.fill(const Color(0xFF4E342E)));
  for (var i = 0; i < 7; i++) {
    final px = bx - s * 0.28 + i * s * 0.075, dip = s * 0.02 * a.wave(4, i * 0.05);
    c.drawCircle(Offset(px, by - s * 0.06), s * 0.02, Art.fill(const Color(0xFFFFF8E1)));
    c.drawLine(Offset(px, by - s * 0.04), Offset(px - s * 0.04, by + s * 0.05 + dip), Art.line(const Color(0xFFFFCC80), s * 0.008));
  }
}

void navratri(Art a) {
  final c = a.c, s = a.s(1);
  a.glow(a.at(0.5, 0.45), s * 0.75, _gold, 0.35);
  // Nine lamps for nine nights, on an arc.
  const nine = [0xFFFFFFFF, 0xFFE53935, 0xFF1565C0, 0xFFFDD835, 0xFF2E7D32, 0xFF9E9E9E, 0xFFFB8C00, 0xFF00ACC1, 0xFFEC407A];
  for (var i = 0; i < 9; i++) {
    final ang = math.pi + (i + 0.5) * math.pi / 9, p = a.at(0.5, 0.52) + Offset(math.cos(ang), math.sin(ang)) * s * 0.44;
    c.drawCircle(p, s * 0.05, Art.fill(Color(nine[i])));
    c.drawCircle(p, s * 0.05, Art.line(_gold, s * 0.008));
    a.flame(p.translate(0, -s * 0.045), s * 0.07, phase: i * 0.11);
  }
  // Crossed dandiya sticks, tapping.
  final o = a.at(0.5, 0.56), tap = 0.1 * a.wave(4);
  for (final side in [-1.0, 1.0]) {
    c.save();
    c.translate(o.dx, o.dy);
    c.rotate(side * (0.62 + tap));
    final stick = Rect.fromCenter(center: Offset.zero, width: s * 0.05, height: s * 0.66);
    c.drawRRect(RRect.fromRectAndRadius(stick, Radius.circular(s * 0.025)), Art.fill(side < 0 ? const Color(0xFFFFB300) : const Color(0xFF00BFA5)));
    for (var k = 0; k < 6; k++) {
      c.drawRect(Rect.fromLTWH(stick.left, stick.top + s * (0.05 + k * 0.1), stick.width, s * 0.03), Art.fill(k.isEven ? const Color(0xFFD81B60) : _white));
    }
    for (final end in [-1.0, 1.0]) {
      c.drawCircle(Offset(0, end * s * 0.35), s * 0.035, Art.fill(_gold));
    }
    c.restore();
  }
  // Swirling garba skirt pattern below.
  final g = a.at(0.5, 1.02);
  for (var i = 0; i < 18; i++) {
    final ang = i * tau / 18 + a.t * tau / 18 * 3;
    c.drawCircle(g + Offset(math.cos(ang) * s * 0.3, math.sin(ang) * s * 0.07), s * 0.02, Art.fill(i % 3 == 0 ? _gold : (i % 3 == 1 ? _white : const Color(0xFFFF80AB))));
  }
}

void gandhiJayanti(Art a) {
  final c = a.c, s = a.s(1);
  const ink = Color(0xFF5D4037);
  // Spinning wheel (charkha).
  final o = a.at(0.4, 0.56), r = s * 0.26;
  c.drawCircle(o, r, Art.line(ink, s * 0.02));
  c.drawCircle(o, r * 0.14, Art.fill(ink));
  for (var i = 0; i < 12; i++) {
    final ang = i * tau / 12 + a.t * tau / 12 * 2;
    c.drawLine(o, o + Offset(math.cos(ang), math.sin(ang)) * r, Art.line(ink, s * 0.008));
  }
  final spindle = a.at(0.86, 0.72);
  c.drawLine(o.translate(0, -r), spindle.translate(0, -s * 0.02), Art.line(const Color(0xFFBCAAA4), s * 0.006));
  c.drawLine(o.translate(0, r), spindle.translate(0, s * 0.02), Art.line(const Color(0xFFBCAAA4), s * 0.006));
  c.drawCircle(spindle, s * 0.035, Art.fill(ink));
  c.drawLine(a.at(0.12, 0.88), a.at(0.94, 0.88), Art.line(ink, s * 0.03));
  c.drawLine(a.at(0.4, 0.88), o, Art.line(ink, s * 0.02));
  c.drawLine(a.at(0.86, 0.88), spindle, Art.line(ink, s * 0.02));
  // Round spectacles.
  final g = a.at(0.62, 0.22);
  for (final side in [-1.0, 1.0]) {
    c.drawCircle(g.translate(side * s * 0.1, 0), s * 0.075, Art.line(ink, s * 0.012));
    c.drawLine(g.translate(side * s * 0.175, 0), g.translate(side * s * 0.25, -s * 0.03), Art.line(ink, s * 0.012));
  }
  c.drawArc(Rect.fromCenter(center: g, width: s * 0.05, height: s * 0.04), math.pi, math.pi, false, Art.line(ink, s * 0.012));
  // A sprig of cotton.
  for (final (x, y) in [(0.14, 0.3), (0.2, 0.18), (0.26, 0.32)]) {
    c.drawLine(a.at(0.2, 0.5), a.at(x, y), Art.line(const Color(0xFF8D6E63), s * 0.008));
    for (final (dx, dy) in [(-0.02, 0.0), (0.02, 0.0), (0.0, -0.02)]) {
      c.drawCircle(a.at(x + dx, y + dy), s * 0.028, Art.fill(_white));
    }
  }
}

void dussehra(Art a) {
  final c = a.c, s = a.s(1);
  a.sun(a.at(0.5, 0.46), s * 0.16, const Color(0xFFFFECB3), rays: 18);
  // Bow, drawn, with a flaming arrow.
  final o = a.at(0.44, 0.52), pull = s * (0.05 + 0.02 * a.wave(2));
  final bow = Path()
    ..moveTo(o.dx - s * 0.1, o.dy - s * 0.4)
    ..quadraticBezierTo(o.dx - s * 0.42, o.dy, o.dx - s * 0.1, o.dy + s * 0.4);
  c.drawPath(bow, Art.line(const Color(0xFF5D2E0C), s * 0.035));
  c.drawPath(bow, Art.line(_gold, s * 0.008));
  c.drawLine(o.translate(-s * 0.1, -s * 0.4), o.translate(pull, 0), Art.line(_white, s * 0.006));
  c.drawLine(o.translate(-s * 0.1, s * 0.4), o.translate(pull, 0), Art.line(_white, s * 0.006));
  final tip = o.translate(-s * 0.46 + pull, 0);
  c.drawLine(o.translate(pull, 0), tip, Art.line(const Color(0xFFFFECB3), s * 0.014));
  a.leaf(tip.translate(s * 0.06, 0), tip.translate(-s * 0.04, 0), const Color(0xFFCFD8DC), fat: 0.4);
  for (final dy in [-0.03, 0.03]) {
    c.drawLine(o.translate(pull, 0), o.translate(pull + s * 0.05, s * dy), Art.line(const Color(0xFFD32F2F), s * 0.012));
  }
  c.save();
  c.translate(tip.dx - s * 0.02, tip.dy);
  c.rotate(math.pi / 2);
  a.flame(Offset.zero, s * 0.12);
  c.restore();
  // Rising embers and marigolds.
  a.drift(compactCount(a, 20), const [Color(0xFFFFE082), Color(0xFFFFAB40)], up: true, sizeMax: 3);
  for (var i = 0; i < 6; i++) {
    a.flower(a.at(0.1 + i * 0.16, 0.98 + (i.isOdd ? 0.04 : 0)), s * 0.06, i.isEven ? const Color(0xFFFFB300) : const Color(0xFFFFEB3B), const Color(0xFF8D4A2B), petals: 10, rot: i * 0.5);
  }
}

void diwali(Art a) {
  a.stars(20, const Color(0xFFFFE082), band: 0.35);
  final c = a.c, s = a.s(1), o = a.at(0.5, 0.56);
  a.glow(o, s * 0.7, const Color(0xFFFFB300), 0.4 + 0.06 * a.wave(2));
  // Rangoli mandala.
  for (final (r, n, col) in [(0.44, 16, Color(0xFFE91E63)), (0.34, 12, Color(0xFFFF9800)), (0.24, 8, Color(0xFFFFEB3B))]) {
    for (var k = 0; k < n; k++) {
      final ang = k * tau / n + (n == 12 ? math.pi / 12 : 0);
      final tip = o + Offset(math.cos(ang), math.sin(ang)) * s * r;
      a.leaf(o + Offset(math.cos(ang), math.sin(ang)) * s * (r - 0.14), tip, col, fat: 0.42);
    }
  }
  c.drawCircle(o, s * 0.1, Art.fill(const Color(0xFF6A1B9A)));
  a.kolam(o, s * 0.09, _white, petals: 8, stroke: s * 0.006);
  // A ring of lamps around it.
  for (var i = 0; i < 8; i++) {
    final ang = i * tau / 8 + math.pi / 8;
    a.diya(o + Offset(math.cos(ang) * s * 0.5, math.sin(ang) * s * 0.5), s * 0.1, phase: i * 0.13);
  }
  // Sparklers.
  for (final (x, ph) in [(0.08, 0.0), (0.92, 0.5)]) {
    final base = a.at(x, 0.22);
    for (var k = 0; k < 10; k++) {
      final ang = k * tau / 10 + a.t * tau * 2, len = s * (0.04 + 0.05 * a.rnd(k + (a.t * 12).floor(), 3));
      c.drawLine(base, base + Offset(math.cos(ang), math.sin(ang)) * len, Art.line(const Color(0xFFFFF59D).withValues(alpha: 0.6 + 0.4 * a.wave(6, ph + k * 0.1).abs()), 1.4));
    }
    c.drawLine(base, base.translate(0, s * 0.2), Art.line(const Color(0xFFBDBDBD), s * 0.008));
  }
}

// -------------------------------------------------------------- Islamic

/// Eight-pointed star tile used in Islamic geometric patterns.
void _khatim(Art a, Offset o, double r, Color color, double stroke) {
  for (final rot in [0.0, math.pi / 4]) {
    a.c.save();
    a.c.translate(o.dx, o.dy);
    a.c.rotate(rot);
    a.c.drawRect(Rect.fromCenter(center: Offset.zero, width: r * 1.42, height: r * 1.42), Art.line(color, stroke));
    a.c.restore();
  }
}

void ramadan(Art a) {
  a.stars(34, const Color(0xFFFFF3C4), band: 0.7);
  final s = a.s(1);
  // Faint geometric lattice.
  for (var i = 0; i < 5; i++) {
    for (var j = 0; j < 3; j++) {
      _khatim(a, Offset((i + (j.isOdd ? 0.5 : 0)) * a.w / 4, a.h * (0.78 + j * 0.11)), s * 0.09, const Color(0xFFE8C468).withValues(alpha: 0.16), 1);
    }
  }
  a.crescent(a.at(0.5, 0.36), s * 0.24, const Color(0xFFF6E3A1), open: -0.6, thickness: 0.58);
  a.star(a.at(0.6, 0.3), s * 0.035, const Color(0xFFF6E3A1));
  // Lanterns hanging at different heights.
  for (final (x, y, k, ph, col) in [
    (0.12, 0.2, 0.2, 0.0, Color(0xFFFFB74D)),
    (0.3, 0.52, 0.16, 0.3, Color(0xFF4DD0E1)),
    (0.72, 0.56, 0.17, 0.6, Color(0xFFFF8A65)),
    (0.9, 0.24, 0.2, 0.85, Color(0xFFFFD54F)),
  ]) {
    a.lantern(a.at(x, y), s * k, const Color(0xFFC9A227), col, phase: ph);
  }
}

void _mosque(Art a, double baseY, Color color, {Color? window}) {
  final c = a.c, s = a.s(1), y = a.at(0, baseY).dy;
  c.drawRect(Rect.fromLTRB(-10, y - s * 0.14, a.w + 10, a.h + 10), Art.fill(color));
  void dome(double x, double r) {
    final o = Offset(a.at(x, 0).dx, y - s * 0.14);
    c.drawPath(
        Path()
          ..moveTo(o.dx - r, o.dy)
          ..cubicTo(o.dx - r * 1.25, o.dy - r * 0.9, o.dx - r * 0.3, o.dy - r * 1.15, o.dx, o.dy - r * 1.5)
          ..cubicTo(o.dx + r * 0.3, o.dy - r * 1.15, o.dx + r * 1.25, o.dy - r * 0.9, o.dx + r, o.dy)
          ..close(),
        Art.fill(color));
    c.drawLine(o.translate(0, -r * 1.5), o.translate(0, -r * 1.8), Art.line(color, s * 0.01));
  }

  void minaret(double x, double hgt) {
    final o = Offset(a.at(x, 0).dx, y);
    c.drawRect(Rect.fromLTWH(o.dx - s * 0.022, o.dy - s * hgt, s * 0.044, s * hgt), Art.fill(color));
    c.drawRect(Rect.fromCenter(center: o.translate(0, -s * hgt * 0.72), width: s * 0.07, height: s * 0.02), Art.fill(color));
    c.drawPath(Path()..moveTo(o.dx - s * 0.03, o.dy - s * hgt)..lineTo(o.dx, o.dy - s * (hgt + 0.08))..lineTo(o.dx + s * 0.03, o.dy - s * hgt)..close(), Art.fill(color));
  }

  dome(0.5, s * 0.17);
  dome(0.24, s * 0.09);
  dome(0.76, s * 0.09);
  minaret(0.06, 0.52);
  minaret(0.94, 0.52);
  minaret(0.36, 0.3);
  minaret(0.64, 0.3);
  if (window != null) {
    for (var i = 0; i < 7; i++) {
      final o = Offset(a.at(0.14 + i * 0.12, 0).dx, y - s * 0.02);
      c.drawRRect(RRect.fromRectAndCorners(Rect.fromCenter(center: o, width: s * 0.045, height: s * 0.09), topLeft: Radius.circular(s * 0.03), topRight: Radius.circular(s * 0.03)),
          Art.fill(window.withValues(alpha: 0.75 + 0.2 * a.wave(2, i * 0.13))));
    }
  }
}

void eidAlFitr(Art a) {
  a.stars(26, const Color(0xFFFFF8E1), band: 0.5);
  final s = a.s(1);
  a.crescent(a.at(0.5, 0.24), s * 0.15, const Color(0xFFF7E7A6), open: -0.35);
  a.star(a.at(0.57, 0.22), s * 0.04, const Color(0xFFF7E7A6));
  for (final (x, y, r) in [(0.14, 0.14, 0.025), (0.86, 0.1, 0.03), (0.24, 0.36, 0.018), (0.8, 0.34, 0.02)]) {
    a.star(a.at(x, y), s * r * (1 + 0.2 * a.wave(3, x)), _white);
  }
  _mosque(a, 1.02, const Color(0xFF07402B), window: const Color(0xFFFFE082));
  a.drift(compactCount(a, 14), const [Color(0xFFF7E7A6), _white], up: true, sizeMax: 2.2);
}

void eidAlAdha(Art a) {
  final c = a.c, s = a.s(1);
  const green = Color(0xFF1B6E4B), gold = Color(0xFFC9A227);
  // Pointed arch frame.
  final l = a.at(0.14, 1.06), r = a.at(0.86, 1.06), top = a.at(0.5, 0.04);
  Path arch(double inset) => Path()
    ..moveTo(l.dx + inset, l.dy)
    ..lineTo(l.dx + inset, a.at(0, 0.5).dy)
    ..quadraticBezierTo(l.dx + inset, a.at(0, 0.2).dy, top.dx, top.dy + inset * 1.4)
    ..quadraticBezierTo(r.dx - inset, a.at(0, 0.2).dy, r.dx - inset, a.at(0, 0.5).dy)
    ..lineTo(r.dx - inset, r.dy);
  c.drawPath(arch(0)..close(), Art.fill(green));
  c.drawPath(arch(s * 0.05)..close(), Art.fill(const Color(0xFFFBF7EE)));
  c.drawPath(arch(s * 0.025), Art.line(gold, s * 0.008));
  // Lattice along the bottom.
  for (var i = 0; i < 4; i++) {
    _khatim(a, a.at(0.29 + i * 0.14, 0.97), s * 0.055, green.withValues(alpha: 0.5), s * 0.006);
  }
  // Crescent and a hanging lamp inside.
  a.crescent(a.at(0.5, 0.36), s * 0.12, gold, open: -0.5);
  a.star(a.at(0.56, 0.33), s * 0.03, gold);
  a.lantern(a.at(0.5, 0.58), s * 0.2, gold, const Color(0xFFFFE082));
  for (final x in [0.3, 0.7]) {
    a.star(a.at(x, 0.62), s * 0.03, green.withValues(alpha: 0.7), points: 8, inner: 0.6);
  }
}

void muharram(Art a) {
  a.stars(22, const Color(0xFFCFD8DC), band: 0.55);
  final c = a.c, s = a.s(1);
  a.crescent(a.at(0.66, 0.26), s * 0.1, const Color(0xFFECEFF1), open: -0.4, thickness: 0.5);
  // Quiet desert dunes at night.
  for (final (y, col, shift) in [(0.66, Color(0xFF37474F), 0.3), (0.78, Color(0xFF2C3940), 0.7), (0.9, Color(0xFF1C262B), 0.4)]) {
    a.hill(a.at(0, y).dy, col, bump: 0.05, shift: shift);
  }
  // A lone palm and a simple border line.
  final base = a.at(0.22, 0.74), top = base.translate(s * 0.02, -s * 0.3);
  c.drawLine(base, top, Art.line(const Color(0xFF10171A), s * 0.02));
  for (var i = 0; i < 6; i++) {
    final ang = -math.pi + i * math.pi / 5;
    a.leaf(top, top + Offset(math.cos(ang), math.sin(ang) * 0.6 + 0.25) * s * 0.14, const Color(0xFF10171A), fat: 0.16);
  }
  for (var i = 0; i < 6; i++) {
    _khatim(a, Offset(a.w * (i + 0.5) / 6, a.h - s * 0.06), s * 0.035, const Color(0xFFB0BEC5).withValues(alpha: 0.3), 1);
  }
}

void miladUnNabi(Art a) {
  a.stars(24, _white, band: 0.5);
  final c = a.c, s = a.s(1);
  // Rays of light behind the green dome.
  final o = a.at(0.5, 0.56);
  for (var i = 0; i < 12; i++) {
    final ang = -math.pi + i * math.pi / 11;
    c.drawLine(o, o + Offset(math.cos(ang), math.sin(ang)) * s * 0.7, Art.line(_white.withValues(alpha: 0.06 + 0.04 * a.wave(2, i * 0.08).abs()), s * 0.05));
  }
  a.glow(o.translate(0, -s * 0.1), s * 0.5, _white, 0.3);
  // Green dome on a drum, with a tall minaret.
  const dome = Color(0xFF2E9E6B), stone = Color(0xFFF1F8E9);
  c.drawRect(Rect.fromLTRB(-10, a.at(0, 0.84).dy, a.w + 10, a.h + 10), Art.fill(stone));
  c.drawRect(Rect.fromCenter(center: a.at(0.5, 0.74), width: s * 0.36, height: s * 0.2), Art.fill(stone));
  c.drawPath(
      Path()
        ..moveTo(o.dx - s * 0.18, o.dy + s * 0.08)
        ..cubicTo(o.dx - s * 0.22, o.dy - s * 0.1, o.dx - s * 0.06, o.dy - s * 0.16, o.dx, o.dy - s * 0.26)
        ..cubicTo(o.dx + s * 0.06, o.dy - s * 0.16, o.dx + s * 0.22, o.dy - s * 0.1, o.dx + s * 0.18, o.dy + s * 0.08)
        ..close(),
      Art.fill(dome));
  c.drawLine(o.translate(0, -s * 0.26), o.translate(0, -s * 0.34), Art.line(_gold, s * 0.01));
  a.crescent(o.translate(0, -s * 0.37), s * 0.03, _gold, open: -math.pi / 2);
  for (var i = 0; i < 4; i++) {
    c.drawRRect(RRect.fromRectAndCorners(Rect.fromCenter(center: a.at(0.38 + i * 0.08, 0.76), width: s * 0.04, height: s * 0.1), topLeft: Radius.circular(s * 0.02), topRight: Radius.circular(s * 0.02)), Art.fill(const Color(0xFF00695C)));
  }
  final m = a.at(0.84, 0.84);
  c.drawRect(Rect.fromLTWH(m.dx - s * 0.03, m.dy - s * 0.62, s * 0.06, s * 0.62), Art.fill(stone));
  for (final y in [0.28, 0.46]) {
    c.drawRect(Rect.fromCenter(center: m.translate(0, -s * y), width: s * 0.1, height: s * 0.025), Art.fill(stone));
  }
  c.drawPath(Path()..moveTo(m.dx - s * 0.04, m.dy - s * 0.62)..lineTo(m.dx, m.dy - s * 0.74)..lineTo(m.dx + s * 0.04, m.dy - s * 0.62)..close(), Art.fill(dome));
}

// ------------------------------------------------------------ Christian

void goodFriday(Art a) {
  final c = a.c, s = a.s(1);
  // Dusk light behind the hill.
  a.glow(a.at(0.5, 0.62), s * 0.8, const Color(0xFFFFCCBC), 0.35);
  for (var i = 0; i < 4; i++) {
    final y = a.at(0, 0.16 + i * 0.09).dy, x = a.w * (0.1 + 0.2 * i) + s * 0.04 * a.wave(1, i * 0.2);
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x, y, s * 0.5, s * 0.03), Radius.circular(s * 0.02)), Art.fill(_white.withValues(alpha: 0.07)));
  }
  final hillY = a.at(0, 0.8).dy;
  a.hill(hillY, const Color(0xFF17121F), bump: 0.07);
  const wood = Color(0xFF17121F);
  for (final (x, hgt, top) in [(0.24, 0.3, 0.76), (0.5, 0.44, 0.7), (0.76, 0.3, 0.77)]) {
    final base = a.at(x, top), wd = s * 0.035 * (hgt / 0.3);
    c.drawRect(Rect.fromLTWH(base.dx - wd / 2, base.dy - s * hgt, wd, s * hgt + s * 0.1), Art.fill(wood));
    c.drawRect(Rect.fromCenter(center: base.translate(0, -s * hgt * 0.72), width: s * hgt * 0.56, height: wd), Art.fill(wood));
  }
}

void easter(Art a) {
  final c = a.c, s = a.s(1);
  a.sun(a.at(0.5, 0.36), s * 0.16, const Color(0xFFFFF59D), rays: 18);
  a.hill(a.at(0, 0.74).dy, const Color(0xFF9CCC65), bump: 0.05, shift: 0.3);
  a.hill(a.at(0, 0.84).dy, const Color(0xFF7CB342), bump: 0.04, shift: 0.75);
  // Decorated eggs in the grass.
  const eggs = [
    (0.2, 0.86, 0.085, Color(0xFFEC407A), Color(0xFFFFF59D)),
    (0.4, 0.9, 0.1, Color(0xFF7E57C2), Color(0xFFFFFFFF)),
    (0.62, 0.88, 0.09, Color(0xFF29B6F6), Color(0xFFFFEB3B)),
    (0.82, 0.92, 0.08, Color(0xFFFFA726), Color(0xFFFFFFFF)),
  ];
  for (final (i, (x, y, r, col, deco)) in eggs.indexed) {
    final o = a.at(x, y), rr = s * r;
    c.save();
    c.translate(o.dx, o.dy);
    c.rotate(0.08 * a.wave(2, i * 0.2));
    final egg = Path()
      ..moveTo(0, -rr * 1.3)
      ..cubicTo(rr * 0.9, -rr * 1.25, rr * 1.05, rr * 0.9, 0, rr)
      ..cubicTo(-rr * 1.05, rr * 0.9, -rr * 0.9, -rr * 1.25, 0, -rr * 1.3);
    c.drawPath(egg, Art.fill(col));
    c.clipPath(egg);
    if (i.isEven) {
      for (final yy in [-0.5, 0.0, 0.5]) {
        final zig = Path()..moveTo(-rr, rr * yy);
        for (var k = 1; k <= 8; k++) {
          zig.lineTo(-rr + k * rr / 4, rr * yy + (k.isOdd ? -rr * 0.14 : 0));
        }
        c.drawPath(zig, Art.line(deco, rr * 0.09));
      }
    } else {
      for (var k = 0; k < 9; k++) {
        c.drawCircle(Offset(((k % 3) - 1) * rr * 0.5, ((k ~/ 3) - 1) * rr * 0.6), rr * 0.11, Art.fill(deco));
      }
    }
    c.restore();
  }
  // Lilies and grass.
  for (final x in [0.08, 0.3, 0.52, 0.72, 0.94]) {
    final b = a.at(x, 1.0);
    for (final (dx, len) in [(-0.02, 0.1), (0.0, 0.13), (0.025, 0.09)]) {
      a.leaf(b, b.translate(s * dx * 2, -s * len), const Color(0xFF558B2F), fat: 0.12);
    }
  }
  for (final (x, y) in [(0.1, 0.7), (0.92, 0.72)]) {
    a.flower(a.at(x, y), s * 0.06, _white, const Color(0xFFFFEB3B), petals: 6, rot: a.t * tau / 6);
  }
}

void christmas(Art a) {
  a.stars(22, _white, band: 0.5);
  final c = a.c, s = a.s(1);
  a.hill(a.at(0, 0.94).dy, const Color(0xFFF1F8FF), bump: 0.03, shift: 0.3);
  // Tree in three tiers, with a trunk.
  c.drawRect(Rect.fromCenter(center: a.at(0.5, 0.92), width: s * 0.08, height: s * 0.12), Art.fill(const Color(0xFF5D4037)));
  for (final (i, (y, wd)) in [(0.86, 0.66), (0.66, 0.52), (0.46, 0.38)].indexed) {
    final apex = a.at(0.5, y - 0.36), base = a.at(0.5, y);
    c.drawPath(Path()..moveTo(apex.dx, apex.dy)..lineTo(base.dx + s * wd / 2, base.dy)..lineTo(base.dx - s * wd / 2, base.dy)..close(),
        Art.fill(Color.lerp(const Color(0xFF1B5E20), const Color(0xFF43A047), i / 2)!));
    // Snow on the edge.
    c.drawPath(
        Path()
          ..moveTo(base.dx - s * wd / 2, base.dy)
          ..quadraticBezierTo(base.dx - s * wd / 4, base.dy - s * 0.035, base.dx, base.dy)
          ..quadraticBezierTo(base.dx + s * wd / 4, base.dy - s * 0.035, base.dx + s * wd / 2, base.dy),
        Art.line(_white, s * 0.018));
  }
  // Lights that twinkle in turn, and baubles.
  const lights = [Color(0xFFFFEB3B), Color(0xFFE53935), Color(0xFF29B6F6), Color(0xFFFF80AB)];
  for (var i = 0; i < 16; i++) {
    final u = i / 15, y = 0.2 + u * 0.62, half = 0.05 + u * 0.24;
    final p = a.at(0.5 + half * math.sin(i * 2.4), y);
    final on = 0.5 + 0.5 * a.wave(3, i * 0.21);
    a.glow(p, s * 0.045, lights[i % 4], 0.6 * on);
    c.drawCircle(p, s * 0.016, Art.fill(lights[i % 4].withValues(alpha: 0.5 + 0.5 * on)));
  }
  final top = a.at(0.5, 0.1);
  a.glow(top, s * 0.16, _gold, 0.6 + 0.2 * a.wave(2));
  a.star(top, s * 0.06, _gold);
  // Presents.
  for (final (x, wd, hgt, col, rib) in [(0.2, 0.14, 0.11, Color(0xFFE53935), Color(0xFFFFEB3B)), (0.79, 0.16, 0.09, Color(0xFF1E88E5), Color(0xFFFFFFFF))]) {
    final r = Rect.fromLTWH(a.at(x, 0).dx - s * wd / 2, a.at(0, 0.97).dy - s * hgt, s * wd, s * hgt);
    c.drawRRect(RRect.fromRectAndRadius(r, Radius.circular(s * 0.01)), Art.fill(col));
    c.drawRect(Rect.fromCenter(center: r.center, width: s * 0.022, height: r.height), Art.fill(rib));
    c.drawRect(Rect.fromCenter(center: r.center, width: r.width, height: s * 0.02), Art.fill(rib));
  }
  a.drift(compactCount(a, 34), const [_white], sizeMin: 1.2, sizeMax: 3.4);
}

List<(double, double, double)> _skyline(Art a) => [
      for (var i = 0; i < 12; i++) (i / 12, 0.1 + 0.2 * a.rnd(i, 21), 1 / 12),
    ];

void _city(Art a, Color color, Color window) {
  final c = a.c, s = a.s(1);
  for (final (i, (x, hgt, wd)) in _skyline(a).indexed) {
    final r = Rect.fromLTWH(a.w * x, a.h - s * hgt, a.w * wd + 1, s * hgt + 2);
    c.drawRect(r, Art.fill(color));
    for (var k = 0; k < 6; k++) {
      if (a.rnd(i * 7 + k, 5) > 0.45) {
        c.drawRect(Rect.fromLTWH(r.left + r.width * (0.2 + (k % 2) * 0.4), r.top + s * 0.03 + (k ~/ 2) * s * 0.05, r.width * 0.2, s * 0.025), Art.fill(window.withValues(alpha: 0.5 + 0.4 * a.rnd(i + k, 9))));
      }
    }
  }
}

void newYearsEve(Art a) {
  a.stars(36, _white, band: 0.7);
  final c = a.c, s = a.s(1), o = a.at(0.5, 0.48);
  a.glow(o, s * 0.6, const Color(0xFFFFD166), 0.3 + 0.08 * a.wave(2));
  // Clock a minute before midnight.
  c.drawCircle(o, s * 0.3, Art.fill(const Color(0xFF14143A)));
  c.drawCircle(o, s * 0.3, Art.line(const Color(0xFFFFD166), s * 0.02));
  for (var i = 0; i < 12; i++) {
    final ang = i * tau / 12, d = Offset(math.sin(ang), -math.cos(ang));
    c.drawLine(o + d * s * 0.25, o + d * s * (i % 3 == 0 ? 0.2 : 0.225), Art.line(const Color(0xFFFFD166), s * (i % 3 == 0 ? 0.014 : 0.007)));
  }
  a.text('12', o.translate(0, -s * 0.15), s * 0.07, const Color(0xFFFFD166));
  c.drawLine(o, o + Offset(math.sin(-0.06), -math.cos(-0.06)) * s * 0.15, Art.line(_white, s * 0.02));
  final minute = -tau / 60 * (1 - 0.6 * a.loop(1));
  c.drawLine(o, o + Offset(math.sin(minute), -math.cos(minute)) * s * 0.22, Art.line(_white, s * 0.012));
  final sec = a.t * tau * 12;
  c.drawLine(o, o + Offset(math.sin(sec), -math.cos(sec)) * s * 0.24, Art.line(const Color(0xFFFF6B6B), s * 0.005));
  c.drawCircle(o, s * 0.02, Art.fill(const Color(0xFFFFD166)));
  _city(a, const Color(0xFF07071C), const Color(0xFFFFD166));
  a.drift(compactCount(a, 18), const [Color(0xFFFFD166), _white, Color(0xFFB39DDB)], sizeMax: 2.6, squares: true);
}

void newYear(Art a) {
  a.stars(30, _white, band: 0.6);
  final s = a.s(1);
  const cols = [Color(0xFFFFD166), Color(0xFFFF6B9D), Color(0xFF4DD0E1), Color(0xFFB388FF), Color(0xFF69F0AE)];
  // The palette of bursts shifts every year, so each year looks its own.
  final shift = a.year % cols.length;
  for (final (i, (x, y, r, ph)) in [(0.2, 0.22, 0.24, 0.0), (0.8, 0.16, 0.2, 0.3), (0.5, 0.06, 0.17, 0.55), (0.9, 0.5, 0.15, 0.75), (0.1, 0.52, 0.15, 0.9)].indexed) {
    final life = a.loop(1, ph);
    // Rocket trail before the burst.
    if (life < 0.12) {
      final from = a.at(x, 0.95), to = a.at(x, y);
      a.c.drawLine(Offset.lerp(from, to, life / 0.12 * 0.8)!, Offset.lerp(from, to, life / 0.12)!, Art.line(cols[(i + shift) % 5].withValues(alpha: 0.8), 1.6));
    }
    a.firework(a.at(x, y), s * r, ((life - 0.12) / 0.88).clamp(0.0, 1.0), cols[(i + shift) % 5], rays: 16);
  }
  // The year, glowing.
  final o = a.at(0.5, 0.56);
  a.glow(o, s * 0.55, cols[shift], 0.28 + 0.06 * a.wave(2));
  a.text('${a.year}', o, s * 0.3, _white, spacing: s * 0.01, shadows: [
    Shadow(color: cols[shift], blurRadius: s * 0.08),
    Shadow(color: cols[(shift + 1) % 5].withValues(alpha: 0.8), blurRadius: s * 0.03, offset: Offset(0, s * 0.01)),
  ]);
  a.c.drawLine(o.translate(-s * 0.3, s * 0.19), o.translate(s * 0.3, s * 0.19), Art.line(cols[shift], s * 0.008));
  _city(a, const Color(0xFF070A1C), cols[shift]);
  a.drift(compactCount(a, 22), cols, sizeMax: 2.8, squares: true);
}

// -------------------------------------------------------- International

Path _heart(Offset o, double r) => Path()
  ..moveTo(o.dx, o.dy + r * 0.9)
  ..cubicTo(o.dx - r * 1.5, o.dy - r * 0.1, o.dx - r * 0.75, o.dy - r * 1.2, o.dx, o.dy - r * 0.35)
  ..cubicTo(o.dx + r * 0.75, o.dy - r * 1.2, o.dx + r * 1.5, o.dy - r * 0.1, o.dx, o.dy + r * 0.9);

void valentinesDay(Art a) {
  final c = a.c, s = a.s(1), o = a.at(0.5, 0.52);
  final beat = 1 + 0.05 * math.pow(math.sin(a.t * tau * 6).abs(), 6);
  a.glow(o, s * 0.7, const Color(0xFFFF80AB), 0.5);
  c.drawPath(_heart(o.translate(s * 0.02, s * 0.03), s * 0.3 * beat), Art.fill(const Color(0xFFAD1457).withValues(alpha: 0.25)));
  c.drawPath(_heart(o, s * 0.3 * beat), Paint()..shader = const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFFFF5C8A), Color(0xFFD81B60)]).createShader(Rect.fromCircle(center: o, radius: s * 0.4)));
  c.drawPath(
      Path()
        ..moveTo(o.dx - s * 0.19, o.dy - s * 0.1)
        ..quadraticBezierTo(o.dx - s * 0.17, o.dy - s * 0.2, o.dx - s * 0.08, o.dy - s * 0.2),
      Art.line(_white.withValues(alpha: 0.7), s * 0.025));
  // Small hearts floating up.
  for (var i = 0; i < compactCount(a, 14); i++) {
    final pr = a.loop(1 + i % 2, a.rnd(i, 3));
    final p = Offset(a.rnd(i, 5) * a.w + s * 0.03 * a.wave(2, i * 0.1), a.h * (1.05 - pr * 1.15));
    c.drawPath(_heart(p, s * (0.02 + 0.025 * a.rnd(i, 7))), Art.fill((i.isEven ? const Color(0xFFD81B60) : const Color(0xFFFF8FAB)).withValues(alpha: (1 - pr) * 0.9)));
  }
  // A rose below.
  final r = a.at(0.5, 0.96);
  c.drawLine(r, r.translate(0, s * 0.14), Art.line(const Color(0xFF2E7D32), s * 0.012));
  a.leaf(r.translate(0, s * 0.07), r.translate(s * 0.08, s * 0.03), const Color(0xFF388E3C), fat: 0.3);
  a.flower(r, s * 0.06, const Color(0xFFC2185B), const Color(0xFFAD1457), petals: 7, rot: a.t * tau / 7);
}

void womensDay(Art a) {
  final c = a.c, s = a.s(1), o = a.at(0.5, 0.4);
  a.glow(o, s * 0.7, const Color(0xFFFFC1E3), 0.4);
  // Venus symbol, in bloom.
  c.drawCircle(o, s * 0.2, Art.line(_white, s * 0.045));
  c.drawLine(o.translate(0, s * 0.2), o.translate(0, s * 0.5), Art.line(_white, s * 0.045));
  c.drawLine(o.translate(-s * 0.11, s * 0.37), o.translate(s * 0.11, s * 0.37), Art.line(_white, s * 0.045));
  for (var i = 0; i < 10; i++) {
    final ang = i * tau / 10 + a.t * tau / 10;
    a.flower(o + Offset(math.cos(ang), math.sin(ang)) * s * 0.2, s * 0.055, i.isEven ? const Color(0xFFFF80AB) : const Color(0xFFFFD54F), _white, petals: 6, rot: -ang);
  }
  a.text('8', o, s * 0.2, _white);
  // Tulips.
  for (final (x, col) in [(0.12, Color(0xFFFF80AB)), (0.26, Color(0xFFFFD54F)), (0.74, Color(0xFFFFD54F)), (0.88, Color(0xFFFF80AB))]) {
    final base = a.at(x, 1.05), top = a.at(x, 0.76) + Offset(s * 0.015 * a.wave(2, x), 0);
    c.drawLine(base, top, Art.line(const Color(0xFFA5D6A7), s * 0.012));
    a.leaf(base.translate(0, -s * 0.08), base.translate(s * 0.07, -s * 0.2), const Color(0xFF81C784), fat: 0.2);
    for (final dx in [-0.025, 0.0, 0.025]) {
      a.leaf(top.translate(s * dx, s * 0.02), top.translate(s * dx * 1.6, -s * 0.09), col, fat: 0.4);
    }
  }
  a.drift(compactCount(a, 14), const [Color(0xFFFFC1E3), _white], sizeMax: 3);
}
