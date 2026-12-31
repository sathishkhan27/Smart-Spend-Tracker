// Festival artwork — Tamil and Indian festivals. Each function is one
// festival's own illustration, drawn with the Art toolkit.
import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'art_kit.dart';

const _gold = Color(0xFFFFC107);
const _leaf = Color(0xFF2E7D32);
const _clay = Color(0xFFB5541C);
const _white = Colors.white;
const _saffron = Color(0xFFFF9933);
const _green = Color(0xFF138808);
const _navy = Color(0xFF0A3D91);

/// Round pot with a neck and rim, centred on [o].
void pot(Art a, Offset o, double r, Color color, {Color? band}) {
  final c = a.c;
  c.drawOval(Rect.fromCenter(center: o, width: r * 2.1, height: r * 1.8), Art.fill(color));
  c.drawOval(Rect.fromCenter(center: o.translate(-r * 0.35, -r * 0.25), width: r * 0.5, height: r * 0.7), Art.fill(_white.withValues(alpha: 0.14)));
  c.drawRect(Rect.fromCenter(center: o.translate(0, -r * 0.92), width: r * 1.1, height: r * 0.3), Art.fill(Color.lerp(color, Colors.black, 0.15)!));
  c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: o.translate(0, -r * 1.1), width: r * 1.45, height: r * 0.2), Radius.circular(r * 0.1)), Art.fill(color));
  if (band != null) {
    for (var i = -4; i <= 4; i++) {
      c.drawCircle(o + Offset(i * r * 0.21, -r * 0.5 + (i * i) * r * 0.012), r * 0.05, Art.fill(band));
    }
    c.drawPath(
        Path()
          ..moveTo(o.dx - r * 0.98, o.dy - r * 0.2)
          ..quadraticBezierTo(o.dx, o.dy + r * 0.12, o.dx + r * 0.98, o.dy - r * 0.2),
        Art.line(band, r * 0.05));
  }
}

/// Sugarcane stalk from [base] to [top] with leaves.
void sugarcane(Art a, Offset base, Offset top, {double phase = 0}) {
  final c = a.c, d = top - base, width = d.distance * 0.045;
  c.drawLine(base, top, Art.line(const Color(0xFF7CB342), width));
  for (var i = 1; i < 7; i++) {
    final q = base + d * (i / 7), n = Offset(-d.dy, d.dx) / d.distance * width * 0.6;
    c.drawLine(q - n, q + n, Art.line(const Color(0xFF33691E), width * 0.22));
  }
  for (final (ang, len) in [(-0.9, 0.34), (0.8, 0.3), (-0.3, 0.4), (0.25, 0.36)]) {
    final sway = 0.08 * a.wave(2, phase + ang);
    final dir = Offset(math.sin(ang + sway), -math.cos(ang + sway));
    a.leaf(top, top + dir * d.distance * len, _leaf, fat: 0.1);
  }
}

// ---------------------------------------------------------------- Tamil

void pongal(Art a) {
  a.sun(a.at(0.5, 0.2), a.s(0.13), const Color(0xFFFFF8D6));
  for (final side in [-1.0, 1.0]) {
    for (var i = 0; i < 2; i++) {
      sugarcane(a, a.at(0.5 + side * (0.34 + i * 0.07), 0.98), a.at(0.5 + side * (0.42 + i * 0.09), 0.14 + i * 0.08), phase: i * 0.3 + side);
    }
  }
  // Brick hearth and fire.
  for (final dx in [-0.19, 0.0, 0.19]) {
    a.c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: a.at(0.5 + dx, 0.93), width: a.s(0.15), height: a.s(0.09)), Radius.circular(a.s(0.015))), Art.fill(const Color(0xFF8D4A2B)));
  }
  for (final dx in [-0.09, 0.09]) {
    a.flame(a.at(0.5 + dx, 0.9), a.s(0.11), phase: dx);
  }
  final o = a.at(0.5, 0.66);
  pot(a, o, a.s(0.2), _clay, band: _white);
  // Turmeric plant tied to the neck.
  a.leaf(o.translate(a.s(0.12), -a.s(0.2)), o.translate(a.s(0.3), -a.s(0.38)), const Color(0xFF558B2F), fat: 0.2);
  a.leaf(o.translate(a.s(0.12), -a.s(0.2)), o.translate(a.s(0.34), -a.s(0.26)), const Color(0xFF7CB342), fat: 0.2);
  // Milk boiling over: foam on the rim, drips down the sides.
  for (var i = 0; i < 9; i++) {
    final x = (i - 4) * 0.035, rise = 0.5 + 0.5 * a.wave(3, i * 0.17);
    a.c.drawCircle(o + Offset(a.s(x), -a.s(0.235 + 0.035 * rise)), a.s(0.036 + 0.012 * rise), Art.fill(_white));
  }
  for (final (dx, ph) in [(-0.13, 0.0), (0.11, 0.4), (-0.03, 0.7)]) {
    final fall = a.loop(2, ph);
    a.c.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(o.dx + a.s(dx) - a.s(0.014), o.dy - a.s(0.2), a.s(0.028), a.s(0.05 + 0.16 * fall)), Radius.circular(a.s(0.014))),
        Art.fill(_white.withValues(alpha: 1 - fall * 0.5)));
  }
  a.kolam(a.at(0.5, 1.06), a.s(0.2), _white.withValues(alpha: 0.9), petals: 8, stroke: a.s(0.007));
}

void mattuPongal(Art a) {
  a.sun(a.at(0.82, 0.14), a.s(0.08), const Color(0xFFFFF59D));
  a.hill(a.stage.bottom - a.s(0.12), const Color(0xFF689F38), bump: 0.03);
  final o = a.at(0.5, 0.55), s = a.s(1), c = a.c;
  const hide = Color(0xFFF5E6D3), dark = Color(0xFF6D4C41);
  // Horns, painted and tipped with bells.
  for (final side in [-1.0, 1.0]) {
    final horn = Path()
      ..moveTo(o.dx + side * s * 0.12, o.dy - s * 0.17)
      ..quadraticBezierTo(o.dx + side * s * 0.36, o.dy - s * 0.3, o.dx + side * s * 0.27, o.dy - s * 0.5);
    c.drawPath(horn, Art.line(side < 0 ? const Color(0xFFE53935) : const Color(0xFF1E88E5), s * 0.05));
    c.drawPath(horn, Art.line(_gold, s * 0.012));
    final tip = Offset(o.dx + side * s * 0.27, o.dy - s * 0.5);
    c.drawCircle(tip.translate(0, s * 0.01 + s * 0.01 * a.wave(4, side)), s * 0.03, Art.fill(_gold));
    // Ears.
    a.leaf(Offset(o.dx + side * s * 0.16, o.dy - s * 0.1), Offset(o.dx + side * s * 0.38, o.dy - s * 0.06), hide, fat: 0.3);
  }
  // Head.
  final head = Path()
    ..moveTo(o.dx - s * 0.2, o.dy - s * 0.18)
    ..quadraticBezierTo(o.dx, o.dy - s * 0.28, o.dx + s * 0.2, o.dy - s * 0.18)
    ..quadraticBezierTo(o.dx + s * 0.17, o.dy + s * 0.14, o.dx + s * 0.12, o.dy + s * 0.26)
    ..quadraticBezierTo(o.dx, o.dy + s * 0.36, o.dx - s * 0.12, o.dy + s * 0.26)
    ..quadraticBezierTo(o.dx - s * 0.17, o.dy + s * 0.14, o.dx - s * 0.2, o.dy - s * 0.18)
    ..close();
  c.drawPath(head, Art.fill(hide));
  c.drawOval(Rect.fromCenter(center: o.translate(0, s * 0.24), width: s * 0.25, height: s * 0.17), Art.fill(const Color(0xFFE8B4A0)));
  for (final side in [-1.0, 1.0]) {
    c.drawCircle(o.translate(side * s * 0.1, -s * 0.03), s * 0.026, Art.fill(dark));
    c.drawCircle(o.translate(side * s * 0.045, s * 0.25), s * 0.016, Art.fill(dark));
  }
  // Kumkum mark and marigold garland.
  c.drawCircle(o.translate(0, -s * 0.13), s * 0.03, Art.fill(const Color(0xFFD32F2F)));
  for (var i = 0; i < 9; i++) {
    final u = i / 8, x = -0.24 + u * 0.48, y = 0.3 + 0.16 * math.sin(u * math.pi);
    a.flower(o + Offset(s * x, s * y), s * 0.045, i.isEven ? const Color(0xFFFF9800) : const Color(0xFFFFEB3B), const Color(0xFF6D4C41), petals: 8, rot: i * 0.4);
  }
}

void kaanumPongal(Art a) {
  a.sun(a.at(0.5, 0.3), a.s(0.15), const Color(0xFFFFF3C4), rays: 16);
  final c = a.c, bank = a.stage.top + a.stage.height * 0.74;
  a.water(bank, a.h - bank, const Color(0xFF4FC3F7), _white.withValues(alpha: 0.55));
  a.hill(bank - a.s(0.02), const Color(0xFF7CB342), bump: 0.035, shift: 0.3);
  // Kites.
  for (final (x, y, col, ph) in [(0.2, 0.2, Color(0xFFE53935), 0.0), (0.82, 0.3, Color(0xFF7B1FA2), 0.4), (0.68, 0.08, Color(0xFF1E88E5), 0.7)]) {
    final o = a.at(x, y) + Offset(a.s(0.02) * a.wave(2, ph), a.s(0.015) * a.wave(3, ph)), k = a.s(0.075);
    c.drawLine(o.translate(0, k), a.at(x - 0.08, 0.76), Art.line(_white.withValues(alpha: 0.7), 1));
    c.drawPath(
        Path()
          ..moveTo(o.dx, o.dy - k)
          ..lineTo(o.dx + k * 0.75, o.dy)
          ..lineTo(o.dx, o.dy + k)
          ..lineTo(o.dx - k * 0.75, o.dy)
          ..close(),
        Art.fill(col));
    c.drawLine(o.translate(0, -k), o.translate(0, k), Art.line(_white.withValues(alpha: 0.6), 1));
    c.drawLine(o.translate(-k * 0.75, 0), o.translate(k * 0.75, 0), Art.line(_white.withValues(alpha: 0.6), 1));
  }
  // A family on the river bank.
  for (final (x, hgt, col) in [(0.36, 0.2, Color(0xFFD81B60)), (0.48, 0.24, Color(0xFF3949AB)), (0.58, 0.14, Color(0xFFF9A825)), (0.67, 0.21, Color(0xFF00897B))]) {
    final base = a.at(x, 0.76), hh = a.s(hgt);
    c.drawCircle(base.translate(0, -hh), hh * 0.17, Art.fill(const Color(0xFF8D5524)));
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(base.dx - hh * 0.2, base.dy - hh * 0.82, hh * 0.4, hh * 0.82), Radius.circular(hh * 0.18)), Art.fill(col));
  }
  // Birds.
  for (var i = 0; i < 4; i++) {
    final o = a.at(0.25 + i * 0.13, 0.46 - (i % 2) * 0.05) + Offset(a.s(0.03) * a.wave(1, i * 0.2), 0), b = a.s(0.03), flap = b * 0.5 * a.wave(4, i * 0.3);
    c.drawPath(
        Path()
          ..moveTo(o.dx - b, o.dy - flap)
          ..quadraticBezierTo(o.dx - b * 0.4, o.dy - b * 0.6, o.dx, o.dy)
          ..quadraticBezierTo(o.dx + b * 0.4, o.dy - b * 0.6, o.dx + b, o.dy - flap),
        Art.line(const Color(0xFF37474F), 1.6));
  }
}

void tamilNewYear(Art a) {
  a.glow(a.at(0.5, 0.5), a.s(0.7), _gold, 0.35);
  a.toran(a.at(-0.05, 0.04), a.at(1.05, 0.04), const Color(0xFF66BB6A), n: 11);
  final c = a.c, o = a.at(0.5, 0.62), s = a.s(1);
  // Brass plate with the three fruits (mukkani), flowers and a mirror.
  c.drawOval(Rect.fromCenter(center: o.translate(0, s * 0.15), width: s * 0.9, height: s * 0.22), Art.fill(const Color(0xFFB8860B)));
  c.drawOval(Rect.fromCenter(center: o.translate(0, s * 0.13), width: s * 0.84, height: s * 0.18), Art.fill(const Color(0xFFFFD54F)));
  // Mirror.
  c.drawOval(Rect.fromCenter(center: o.translate(0, -s * 0.2), width: s * 0.3, height: s * 0.38), Art.fill(const Color(0xFFB8860B)));
  c.drawOval(Rect.fromCenter(center: o.translate(0, -s * 0.2), width: s * 0.24, height: s * 0.32), Art.fill(const Color(0xFFE3F2FD)));
  c.drawOval(Rect.fromCenter(center: o.translate(-s * 0.04, -s * 0.25), width: s * 0.05, height: s * 0.14), Art.fill(_white.withValues(alpha: 0.8)));
  // Mango, banana, jackfruit.
  c.drawOval(Rect.fromCenter(center: o.translate(-s * 0.25, s * 0.02), width: s * 0.2, height: s * 0.24), Art.fill(const Color(0xFFFFB300)));
  c.drawOval(Rect.fromCenter(center: o.translate(-s * 0.29, -s * 0.03), width: s * 0.07, height: s * 0.1), Art.fill(const Color(0xFFFF7043).withValues(alpha: 0.7)));
  a.leaf(o.translate(-s * 0.25, -s * 0.1), o.translate(-s * 0.16, -s * 0.2), _leaf, fat: 0.3);
  for (var i = 0; i < 3; i++) {
    c.drawArc(Rect.fromCenter(center: o.translate(s * (0.02 + i * 0.045), s * 0.02), width: s * 0.26, height: s * 0.3), 0.3, 2.2, false, Art.line(const Color(0xFFFDD835), s * 0.05));
  }
  c.drawOval(Rect.fromCenter(center: o.translate(s * 0.27, s * 0.0), width: s * 0.24, height: s * 0.3), Art.fill(const Color(0xFF9CCC65)));
  for (var i = 0; i < 12; i++) {
    c.drawCircle(o + Offset(s * (0.2 + (i % 4) * 0.045), s * (-0.08 + (i ~/ 4) * 0.07)), s * 0.012, Art.fill(const Color(0xFF558B2F)));
  }
  for (final x in [-0.38, -0.08, 0.12, 0.4]) {
    a.flower(o.translate(s * x, s * 0.16), s * 0.05, x.abs() > 0.2 ? const Color(0xFFFFEB3B) : const Color(0xFFFF7043), const Color(0xFF8D4A2B), petals: 9, rot: a.t * tau);
  }
  for (final x in [0.12, 0.88]) {
    a.diya(a.at(x, 0.9), s * 0.14, phase: x);
  }
  a.kolam(a.at(0.5, 1.07), s * 0.17, _white.withValues(alpha: 0.85), petals: 12, stroke: s * 0.006);
}

void chithirai(Art a) {
  a.glow(a.at(0.5, 0.4), a.s(0.8), _gold, 0.3);
  a.stars(18, const Color(0xFFFFE082), band: 0.5);
  final c = a.c, s = a.s(1);
  // Temple tower (gopuram) in tiers.
  const tiers = 7;
  for (var i = 0; i < tiers; i++) {
    final wd = 0.62 - i * 0.07, y = 0.92 - i * 0.105;
    final r = Rect.fromCenter(center: a.at(0.5, y), width: s * wd, height: s * 0.1);
    c.drawRRect(RRect.fromRectAndRadius(r, Radius.circular(s * 0.012)), Art.fill(i.isEven ? const Color(0xFFFFB74D) : const Color(0xFFFF8A65)));
    final n = 7 - i;
    for (var k = 0; k < n; k++) {
      c.drawCircle(Offset(r.left + r.width * (k + 0.5) / n, r.center.dy), s * 0.014, Art.fill([const Color(0xFF26A69A), const Color(0xFFEC407A), const Color(0xFF5C6BC0)][(k + i) % 3]));
    }
  }
  final top = a.at(0.5, 0.92 - tiers * 0.105);
  c.drawArc(Rect.fromCenter(center: top.translate(0, s * 0.03), width: s * 0.2, height: s * 0.14), math.pi, math.pi, true, Art.fill(_gold));
  for (final dx in [-0.06, 0.0, 0.06]) {
    c.drawLine(top.translate(s * dx, -s * 0.03), top.translate(s * dx, -s * 0.09), Art.line(_gold, s * 0.012));
    c.drawCircle(top.translate(s * dx, -s * 0.1), s * 0.014, Art.fill(_gold));
  }
  c.drawRRect(RRect.fromRectAndCorners(Rect.fromCenter(center: a.at(0.5, 0.93), width: s * 0.13, height: s * 0.12), topLeft: Radius.circular(s * 0.07), topRight: Radius.circular(s * 0.07)), Art.fill(const Color(0xFF4E1A2D)));
  // Festival flags.
  for (final side in [-1.0, 1.0]) {
    final base = a.at(0.5 + side * 0.4, 0.95), tip = base.translate(0, -s * 0.5), f = s * 0.03 * a.wave(3, side);
    c.drawLine(base, tip, Art.line(const Color(0xFFFFE082), s * 0.012));
    c.drawPath(
        Path()
          ..moveTo(tip.dx, tip.dy)
          ..quadraticBezierTo(tip.dx - side * s * 0.08, tip.dy + s * 0.03 + f, tip.dx - side * s * 0.16, tip.dy + s * 0.05)
          ..lineTo(tip.dx, tip.dy + s * 0.11)
          ..close(),
        Art.fill(side < 0 ? const Color(0xFFFFEB3B) : const Color(0xFFFF7043)));
  }
}

void aadiPerukku(Art a) {
  a.sun(a.at(0.78, 0.16), a.s(0.09), const Color(0xFFFFF59D));
  final c = a.c, s = a.s(1), river = a.stage.top + a.stage.height * 0.5;
  a.hill(river - s * 0.04, const Color(0xFF2E7D32), bump: 0.04, shift: 0.25);
  // Coconut palms on the far bank.
  for (final (x, hgt) in [(0.12, 0.34), (0.26, 0.26), (0.92, 0.3)]) {
    final base = a.at(x, 0.5), top = base.translate(s * 0.03, -s * hgt);
    c.drawPath(
        Path()
          ..moveTo(base.dx, base.dy)
          ..quadraticBezierTo(base.dx - s * 0.02, base.dy - s * hgt * 0.5, top.dx, top.dy),
        Art.line(const Color(0xFF6D4C41), s * 0.022));
    for (var i = 0; i < 6; i++) {
      final ang = -math.pi + i * math.pi / 5 + 0.05 * a.wave(2, x + i);
      a.leaf(top, top + Offset(math.cos(ang), math.sin(ang) * 0.7 + 0.2) * s * 0.15, const Color(0xFF388E3C), fat: 0.16);
    }
  }
  a.water(river, a.h - river, const Color(0xFF0288D1), _white.withValues(alpha: 0.5));
  // Leaf boats carrying lamps down the river.
  for (final (ph, y, k) in [(0.0, 0.62, 1.0), (0.35, 0.78, 1.25), (0.7, 0.93, 1.5)]) {
    final x = -0.2 + a.loop(1, ph) * 1.4, o = a.at(x, y) + Offset(0, s * 0.008 * a.wave(3, ph)), b = s * 0.07 * k;
    c.drawOval(Rect.fromCenter(center: o, width: b * 2.2, height: b * 0.7), Art.fill(const Color(0xFF7CB342)));
    c.drawOval(Rect.fromCenter(center: o.translate(0, -b * 0.06), width: b * 1.8, height: b * 0.45), Art.fill(const Color(0xFF9CCC65)));
    a.flower(o.translate(-b * 0.55, -b * 0.08), b * 0.26, const Color(0xFFFFEB3B), const Color(0xFFFF7043), petals: 7);
    a.diya(o.translate(b * 0.15, -b * 0.12), b * 0.8, phase: ph);
  }
}

void deepavali(Art a) {
  a.stars(26, const Color(0xFFFFE082), band: 0.55);
  final c = a.c, s = a.s(1);
  for (final (x, y, r, ph, col) in [(0.2, 0.16, 0.2, 0.0, Color(0xFFFFD54F)), (0.82, 0.24, 0.17, 0.35, Color(0xFFFF80AB)), (0.55, 0.08, 0.14, 0.68, Color(0xFF80DEEA))]) {
    a.firework(a.at(x, y), s * r, a.loop(1, ph), col);
  }
  // Tall brass lamp (kuthu vilakku) with five flames.
  final o = a.at(0.5, 0.56);
  const brass = Color(0xFFD4A017), dark = Color(0xFF9A7209);
  c.drawOval(Rect.fromCenter(center: a.at(0.5, 0.97), width: s * 0.46, height: s * 0.09), Art.fill(dark));
  c.drawOval(Rect.fromCenter(center: a.at(0.5, 0.95), width: s * 0.36, height: s * 0.07), Art.fill(brass));
  c.drawRect(Rect.fromCenter(center: a.at(0.5, 0.78), width: s * 0.045, height: s * 0.36), Art.fill(brass));
  for (final y in [0.7, 0.8, 0.9]) {
    c.drawOval(Rect.fromCenter(center: a.at(0.5, y), width: s * 0.11, height: s * 0.05), Art.fill(dark));
  }
  c.drawOval(Rect.fromCenter(center: o, width: s * 0.5, height: s * 0.13), Art.fill(dark));
  c.drawOval(Rect.fromCenter(center: o.translate(0, -s * 0.015), width: s * 0.46, height: s * 0.09), Art.fill(brass));
  c.drawRect(Rect.fromCenter(center: o.translate(0, -s * 0.1), width: s * 0.03, height: s * 0.16), Art.fill(brass));
  a.star(o.translate(0, -s * 0.2), s * 0.045, _gold, points: 8, inner: 0.6);
  for (var i = 0; i < 5; i++) {
    final x = (i - 2) * 0.1;
    a.flame(o.translate(s * x, -s * 0.03 + (x * x) * s * 0.9), s * 0.1, phase: i * 0.2);
  }
  // Rows of clay lamps.
  for (final (x, y, k) in [(0.1, 0.9, 0.12), (0.26, 1.0, 0.14), (0.74, 1.0, 0.14), (0.9, 0.9, 0.12)]) {
    a.diya(a.at(x, y), s * k, phase: x * 3);
  }
  a.drift(compactCount(a, 14), const [Color(0xFFFFD54F), Color(0xFFFFAB40)], up: true, sizeMax: 2.4);
}

void karthigaiDeepam(Art a) {
  a.stars(30, _white, band: 0.5);
  final c = a.c, s = a.s(1);
  a.crescent(a.at(0.84, 0.12), s * 0.05, const Color(0xFFFFF8E1), open: 0.2);
  // The sacred hill with the great flame (Mahadeepam) on its summit.
  final peak = a.at(0.5, 0.3);
  final hillPath = Path()
    ..moveTo(a.at(-0.2, 0.86).dx, a.at(0, 0.86).dy)
    ..quadraticBezierTo(a.at(0.26, 0.74).dx, a.at(0, 0.5).dy, peak.dx - s * 0.05, peak.dy)
    ..quadraticBezierTo(peak.dx, peak.dy - s * 0.02, peak.dx + s * 0.05, peak.dy)
    ..quadraticBezierTo(a.at(0.76, 0.52).dx, a.at(0, 0.56).dy, a.at(1.2, 0.86).dx, a.at(0, 0.86).dy)
    ..close();
  c.drawPath(hillPath, Art.fill(const Color(0xFF12091F)));
  a.glow(peak.translate(0, -s * 0.06), s * 0.5, const Color(0xFFFF8F00), 0.55 + 0.1 * a.wave(3));
  a.flame(peak.translate(0, -s * 0.005), s * 0.2);
  // Steps of lamps below.
  var i = 0;
  for (final (y, n, k) in [(0.82, 7, 0.085), (0.92, 6, 0.1), (1.03, 5, 0.12)]) {
    c.drawRect(Rect.fromLTWH(0, a.at(0, y).dy + s * 0.03, a.w, s * 0.11), Art.fill(Color.lerp(const Color(0xFF2A1238), const Color(0xFF4A1942), (y - 0.8) * 4)!));
    for (var j = 0; j < n; j++) {
      a.diya(a.at((j + 0.5) / n, y), s * k, phase: (i++) * 0.13);
    }
  }
}

// --------------------------------------------------------------- Indian

void _chakra(Art a, Offset o, double r, Color color, {bool spin = true}) {
  a.c.drawCircle(o, r, Art.line(color, r * 0.1));
  a.c.drawCircle(o, r * 0.14, Art.fill(color));
  for (var i = 0; i < 24; i++) {
    final ang = i * tau / 24 + (spin ? a.t * tau / 24 * 6 : 0);
    a.c.drawLine(o, o + Offset(math.cos(ang), math.sin(ang)) * r * 0.95, Art.line(color, r * 0.035));
  }
}

void republicDay(Art a) {
  final c = a.c, s = a.s(1);
  // Tricolour sky.
  final r = Offset.zero & a.size;
  c.drawRect(r, Paint()..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [_saffron, Color(0xFFFFF7EC), Color(0xFFFFFFFF), Color(0xFFE8F5E9), _green], stops: [0, 0.3, 0.5, 0.7, 1]).createShader(r));
  // Jets trailing the three colours.
  for (final (i, col) in [(0, _saffron), (1, _white), (2, _green)]) {
    final pr = a.loop(1), y = 0.1 + i * 0.045;
    final head = a.at(-0.1 + pr * 1.3, y - pr * 0.06);
    c.drawLine(a.at(-0.2, y + 0.02), head, Art.line(col == _white ? const Color(0xFFECEFF1) : col, s * 0.022));
    a.leaf(head.translate(-s * 0.03, s * 0.004), head.translate(s * 0.035, -s * 0.004), const Color(0xFF455A64), fat: 0.35);
  }
  // India Gate.
  const stone = Color(0xFFD9B98A), shade = Color(0xFFB8935F);
  final base = a.at(0.5, 0.96);
  c.drawRect(Rect.fromCenter(center: base.translate(0, -s * 0.02), width: s * 0.66, height: s * 0.05), Art.fill(shade));
  c.drawRect(Rect.fromLTWH(base.dx - s * 0.27, base.dy - s * 0.5, s * 0.54, s * 0.46), Art.fill(stone));
  c.drawRRect(RRect.fromRectAndCorners(Rect.fromLTWH(base.dx - s * 0.1, base.dy - s * 0.38, s * 0.2, s * 0.34), topLeft: Radius.circular(s * 0.1), topRight: Radius.circular(s * 0.1)), Art.fill(const Color(0xFFFFF7EC)));
  for (final side in [-1.0, 1.0]) {
    c.drawRRect(RRect.fromRectAndCorners(Rect.fromCenter(center: base.translate(side * s * 0.195, -s * 0.16), width: s * 0.07, height: s * 0.16), topLeft: Radius.circular(s * 0.035), topRight: Radius.circular(s * 0.035)), Art.fill(shade));
  }
  c.drawRect(Rect.fromLTWH(base.dx - s * 0.3, base.dy - s * 0.55, s * 0.6, s * 0.06), Art.fill(shade));
  c.drawRect(Rect.fromLTWH(base.dx - s * 0.2, base.dy - s * 0.62, s * 0.4, s * 0.07), Art.fill(stone));
  c.drawArc(Rect.fromCenter(center: base.translate(0, -s * 0.62), width: s * 0.2, height: s * 0.1), math.pi, math.pi, true, Art.fill(shade));
  _chakra(a, a.at(0.5, 0.26), s * 0.1, _navy);
}

void mahaShivaratri(Art a) {
  a.stars(34, _white, band: 0.6);
  final c = a.c, s = a.s(1);
  a.crescent(a.at(0.5, 0.2), s * 0.11, const Color(0xFFE3F2FD), open: -math.pi / 2, thickness: 0.5);
  // Snow peaks (Kailash).
  for (final (x, y, wd, col) in [(0.18, 0.5, 0.5, Color(0xFF1B2F5C)), (0.82, 0.55, 0.5, Color(0xFF1B2F5C)), (0.5, 0.36, 0.7, Color(0xFF2A4580))]) {
    final p = a.at(x, y);
    c.drawPath(Path()..moveTo(p.dx, p.dy)..lineTo(p.dx + s * wd / 2, a.at(0, 1.1).dy)..lineTo(p.dx - s * wd / 2, a.at(0, 1.1).dy)..close(), Art.fill(col));
    c.drawPath(
        Path()
          ..moveTo(p.dx, p.dy)
          ..lineTo(p.dx + s * wd * 0.11, p.dy + s * 0.14)
          ..lineTo(p.dx + s * wd * 0.04, p.dy + s * 0.11)
          ..lineTo(p.dx, p.dy + s * 0.17)
          ..lineTo(p.dx - s * wd * 0.05, p.dy + s * 0.1)
          ..lineTo(p.dx - s * wd * 0.11, p.dy + s * 0.14)
          ..close(),
        Art.fill(const Color(0xFFE3F2FD)));
  }
  // Trident with a small drum.
  final o = a.at(0.5, 0.62);
  const metal = Color(0xFFCFD8DC);
  a.glow(o, s * 0.4, const Color(0xFF81D4FA), 0.3 + 0.08 * a.wave(2));
  c.drawLine(o.translate(0, -s * 0.2), o.translate(0, s * 0.34), Art.line(metal, s * 0.022));
  c.drawPath(
      Path()
        ..moveTo(o.dx - s * 0.12, o.dy - s * 0.26)
        ..quadraticBezierTo(o.dx - s * 0.12, o.dy - s * 0.1, o.dx, o.dy - s * 0.1)
        ..quadraticBezierTo(o.dx + s * 0.12, o.dy - s * 0.1, o.dx + s * 0.12, o.dy - s * 0.26),
      Art.line(metal, s * 0.022));
  for (final dx in [-0.12, 0.0, 0.12]) {
    final tip = o.translate(s * dx, -s * (dx == 0 ? 0.34 : 0.3));
    a.leaf(tip.translate(0, s * 0.09), tip, metal, fat: 0.35);
  }
  final d = o.translate(0, s * 0.06);
  c.drawPath(Path()..moveTo(d.dx - s * 0.06, d.dy - s * 0.035)..lineTo(d.dx + s * 0.06, d.dy + s * 0.035)..lineTo(d.dx + s * 0.06, d.dy - s * 0.035)..lineTo(d.dx - s * 0.06, d.dy + s * 0.035)..close(), Art.fill(const Color(0xFFB5541C)));
}

void holi(Art a) {
  final c = a.c, s = a.s(1);
  const cols = [Color(0xFFE91E63), Color(0xFFFFC107), Color(0xFF00BCD4), Color(0xFF8BC34A), Color(0xFF9C27B0), Color(0xFFFF5722)];
  // Clouds of colour.
  for (var i = 0; i < 9; i++) {
    final o = Offset(a.rnd(i, 3) * a.w, a.rnd(i, 5) * a.h * 0.9);
    a.glow(o, s * (0.3 + 0.2 * a.rnd(i, 8)) * (1 + 0.08 * a.wave(1, i * 0.1)), cols[i % 6], 0.42);
  }
  // Splashes thrown from the middle.
  final o = a.at(0.5, 0.56);
  for (var i = 0; i < 6; i++) {
    final ang = -math.pi / 2 + (i - 2.5) * 0.48, reach = s * (0.34 + 0.05 * a.wave(2, i * 0.17));
    final tip = o + Offset(math.cos(ang), math.sin(ang)) * reach;
    final n = Offset(-math.sin(ang), math.cos(ang)) * s * 0.07;
    c.drawPath(
        Path()
          ..moveTo(o.dx, o.dy)
          ..quadraticBezierTo(o.dx + (tip.dx - o.dx) * 0.5 + n.dx, o.dy + (tip.dy - o.dy) * 0.5 + n.dy, tip.dx, tip.dy)
          ..quadraticBezierTo(o.dx + (tip.dx - o.dx) * 0.5 - n.dx, o.dy + (tip.dy - o.dy) * 0.5 - n.dy, o.dx, o.dy),
        Art.fill(cols[i].withValues(alpha: 0.9)));
    c.drawCircle(tip, s * 0.045, Art.fill(cols[i]));
    for (var k = 1; k <= 3; k++) {
      c.drawCircle(tip + Offset(math.cos(ang + k * 0.5 - 1), math.sin(ang + k * 0.5 - 1)) * (s * 0.07 * k * 0.6), s * 0.016, Art.fill(cols[i]));
    }
  }
  // Plates of colour powder.
  for (var i = 0; i < 5; i++) {
    final p = a.at(0.14 + i * 0.18, 0.92 + (i.isOdd ? 0.05 : 0));
    c.drawOval(Rect.fromCenter(center: p.translate(0, s * 0.03), width: s * 0.17, height: s * 0.06), Art.fill(const Color(0xFFB0BEC5)));
    c.drawArc(Rect.fromCenter(center: p.translate(0, s * 0.03), width: s * 0.14, height: s * 0.14), math.pi, math.pi, true, Art.fill(cols[(i + 1) % 6]));
  }
  a.drift(compactCount(a, 22), cols, sizeMin: 2, sizeMax: 5);
}

void ugadi(Art a) {
  a.sun(a.at(0.5, 0.26), a.s(0.11), const Color(0xFFFFE082));
  a.toran(a.at(-0.05, 0.03), a.at(1.05, 0.03), const Color(0xFF7CB342), n: 10);
  final c = a.c, s = a.s(1), o = a.at(0.5, 0.7);
  // Kalash: brass pot, mango leaves, coconut.
  pot(a, o, s * 0.17, const Color(0xFFD4A017), band: const Color(0xFFB71C1C));
  for (var i = 0; i < 5; i++) {
    final ang = -math.pi / 2 + (i - 2) * 0.42;
    a.leaf(o.translate(0, -s * 0.19), o.translate(0, -s * 0.19) + Offset(math.cos(ang), math.sin(ang)) * s * 0.2, i.isEven ? _leaf : const Color(0xFF43A047), fat: 0.25);
  }
  c.drawOval(Rect.fromCenter(center: o.translate(0, -s * 0.27), width: s * 0.16, height: s * 0.19), Art.fill(const Color(0xFF8D6E63)));
  a.leaf(o.translate(0, -s * 0.34), o.translate(0, -s * 0.43), const Color(0xFFA1887F), fat: 0.3);
  // Neem flowers and raw mango (the six tastes).
  for (var i = 0; i < 7; i++) {
    final p = a.at(0.1 + a.rnd(i, 4) * 0.25, 0.5 + a.rnd(i, 6) * 0.3);
    a.flower(p, s * 0.028, _white, const Color(0xFFFFEB3B), petals: 5, rot: i.toDouble());
  }
  c.drawOval(Rect.fromCenter(center: a.at(0.82, 0.78), width: s * 0.16, height: s * 0.21), Art.fill(const Color(0xFF8BC34A)));
  a.leaf(a.at(0.82, 0.68), a.at(0.92, 0.6), _leaf, fat: 0.3);
  a.kolam(a.at(0.5, 1.07), s * 0.18, const Color(0xFFD84315).withValues(alpha: 0.8), petals: 10, stroke: s * 0.006);
}

void vishu(Art a) {
  final c = a.c, s = a.s(1);
  a.glow(a.at(0.5, 0.6), s * 0.7, _white, 0.5);
  // Golden shower (kani konna) flowers hanging down.
  for (var i = 0; i < 7; i++) {
    final x = 0.08 + i * 0.14, len = 0.26 + 0.14 * a.rnd(i, 3), sway = 0.02 * a.wave(2, i * 0.15);
    final top = a.at(x, -0.04);
    for (var k = 0; k < 9; k++) {
      final u = k / 8, p = top + Offset(s * sway * u * 4, s * len * u);
      c.drawCircle(p + Offset(s * 0.022 * (k.isEven ? 1 : -1), 0), s * (0.03 - 0.014 * u), Art.fill(const Color(0xFFFDD835)));
      c.drawCircle(p, s * 0.008, Art.fill(const Color(0xFFF57F17)));
    }
    a.leaf(top, top.translate(s * 0.07, s * 0.06), const Color(0xFF558B2F), fat: 0.25);
  }
  // Bronze uruli with the Vishukkani offerings and a lamp.
  final o = a.at(0.5, 0.82);
  c.drawOval(Rect.fromCenter(center: o, width: s * 0.74, height: s * 0.2), Art.fill(const Color(0xFF8D6E2F)));
  c.drawOval(Rect.fromCenter(center: o.translate(0, -s * 0.02), width: s * 0.66, height: s * 0.13), Art.fill(const Color(0xFFC9A227)));
  c.drawOval(Rect.fromCenter(center: o.translate(-s * 0.18, -s * 0.07), width: s * 0.22, height: s * 0.17), Art.fill(const Color(0xFFFFB300)));
  c.drawOval(Rect.fromCenter(center: o.translate(0.0, -s * 0.09), width: s * 0.2, height: s * 0.2), Art.fill(const Color(0xFFFFF8E1)));
  c.drawOval(Rect.fromCenter(center: o.translate(s * 0.18, -s * 0.07), width: s * 0.2, height: s * 0.16), Art.fill(const Color(0xFF7CB342)));
  for (var i = 0; i < 6; i++) {
    c.drawCircle(o.translate(s * (-0.26 + i * 0.105), s * 0.0), s * 0.03, Art.fill(_gold));
  }
  a.diya(a.at(0.5, 0.56), s * 0.14, clay: const Color(0xFFC9A227));
}

void rakshaBandhan(Art a) {
  final c = a.c, s = a.s(1), o = a.at(0.5, 0.55);
  a.glow(o, s * 0.65, const Color(0xFFFFD54F), 0.5);
  // The thread, with beads, swaying.
  final sway = s * 0.02 * a.wave(2);
  final thread = Path()
    ..moveTo(a.at(-0.2, 0.55).dx, o.dy + sway)
    ..quadraticBezierTo(a.at(0.2, 0.5).dx, o.dy - s * 0.06, o.dx, o.dy)
    ..quadraticBezierTo(a.at(0.8, 0.6).dx, o.dy + s * 0.06, a.at(1.2, 0.55).dx, o.dy - sway);
  c.drawPath(thread, Art.line(const Color(0xFFD81B60), s * 0.022));
  c.drawPath(thread, Art.line(_gold, s * 0.007));
  final m = thread.computeMetrics().first;
  for (final u in [0.2, 0.28, 0.72, 0.8]) {
    c.drawCircle(m.getTangentForOffset(m.length * u)!.position, s * 0.026, Art.fill(u < 0.5 ? const Color(0xFF00897B) : const Color(0xFFFFB300)));
  }
  // The medallion.
  for (var i = 0; i < 16; i++) {
    final ang = i * tau / 16 + a.t * tau / 16;
    c.drawCircle(o + Offset(math.cos(ang), math.sin(ang)) * s * 0.215, s * 0.03, Art.fill(i.isEven ? const Color(0xFFD81B60) : _gold));
  }
  a.flower(o, s * 0.2, const Color(0xFFFF7043), const Color(0xFFFFF8E1), petals: 12, rot: -a.t * tau / 12);
  c.drawCircle(o, s * 0.075, Art.fill(const Color(0xFFD81B60)));
  a.star(o, s * 0.05, _gold, points: 8, inner: 0.55);
  // Offering plate: lamp, sweets, kumkum.
  final p = a.at(0.5, 0.95);
  c.drawOval(Rect.fromCenter(center: p, width: s * 0.66, height: s * 0.13), Art.fill(const Color(0xFFC9A227)));
  a.diya(p.translate(-s * 0.2, -s * 0.03), s * 0.11);
  for (var i = 0; i < 3; i++) {
    c.drawCircle(p.translate(s * (0.02 + i * 0.08), -s * 0.03), s * 0.035, Art.fill(const Color(0xFFFFB74D)));
  }
  c.drawCircle(p.translate(s * 0.25, -s * 0.02), s * 0.03, Art.fill(const Color(0xFFC62828)));
}

void independenceDay(Art a) {
  a.stars(20, _white, band: 0.4);
  final c = a.c, s = a.s(1);
  for (final (x, y, r, ph, col) in [(0.16, 0.2, 0.16, 0.0, _saffron), (0.86, 0.16, 0.15, 0.45, _green), (0.6, 0.06, 0.11, 0.75, _white)]) {
    a.firework(a.at(x, y), s * r, a.loop(1, ph), col);
  }
  // Waving flag on a pole.
  final pole = a.at(0.24, 0.98), top = a.at(0.24, 0.2);
  c.drawLine(pole, top, Art.line(const Color(0xFFCFD8DC), s * 0.02));
  c.drawCircle(top, s * 0.022, Art.fill(_gold));
  const fw = 0.56, fh = 0.34;
  for (final (i, col) in [(0, _saffron), (1, _white), (2, _green)]) {
    final path = Path();
    for (var e = 0; e < 2; e++) {
      for (var k = 0; k <= 20; k++) {
        final u = e == 0 ? k / 20 : 1 - k / 20;
        final wav = s * 0.022 * u * math.sin(u * 5 - a.t * tau * 3);
        final p = top + Offset(s * fw * u, s * (0.02 + fh * (i + e) / 3) + wav);
        (e == 0 && k == 0) ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
      }
    }
    c.drawPath(path..close(), Art.fill(col));
  }
  final mid = top + Offset(s * fw * 0.5, s * (0.02 + fh / 2) + s * 0.011 * math.sin(2.5 - a.t * tau * 3));
  _chakra(a, mid, s * 0.045, _navy, spin: false);
  // Red Fort ramparts.
  const fort = Color(0xFF8E2A1E);
  final gy = a.at(0, 0.84).dy;
  c.drawRect(Rect.fromLTRB(a.at(0.36, 0).dx, gy, a.w + 10, a.h), Art.fill(fort));
  for (var x = 0.36; x < 1.3; x += 0.07) {
    c.drawRect(Rect.fromLTWH(a.at(x, 0).dx, gy - s * 0.035, s * 0.04, s * 0.04), Art.fill(fort));
  }
  for (final x in [0.52, 0.86]) {
    c.drawRect(Rect.fromCenter(center: Offset(a.at(x, 0).dx, gy - s * 0.07), width: s * 0.09, height: s * 0.2), Art.fill(fort));
    c.drawArc(Rect.fromCenter(center: Offset(a.at(x, 0).dx, gy - s * 0.17), width: s * 0.12, height: s * 0.1), math.pi, math.pi, true, Art.fill(const Color(0xFFECEFF1)));
  }
}

void janmashtami(Art a) {
  a.stars(26, const Color(0xFFFFE082), band: 0.5);
  final c = a.c, s = a.s(1);
  a.crescent(a.at(0.84, 0.14), s * 0.06, const Color(0xFFFFF8E1), open: 0.3);
  // Peacock feather.
  final base = a.at(0.3, 0.98), eye = a.at(0.44, 0.3);
  final quill = Path()
    ..moveTo(base.dx, base.dy)
    ..quadraticBezierTo(a.at(0.26, 0.6).dx, a.at(0, 0.6).dy, eye.dx, eye.dy);
  c.drawPath(quill, Art.line(const Color(0xFFE0E0E0), s * 0.01));
  final m = quill.computeMetrics().first;
  for (var i = 4; i < 30; i++) {
    final tan = m.getTangentForOffset(m.length * i / 30)!;
    final n = Offset(-tan.vector.dy, tan.vector.dx), len = s * (0.05 + 0.13 * (i / 30)) * (1 + 0.04 * a.wave(2, i * 0.05));
    for (final side in [-1.0, 1.0]) {
      c.drawLine(tan.position, tan.position + (n * side + tan.vector * 0.6) * len, Art.line(Color.lerp(const Color(0xFF00897B), const Color(0xFF7CB342), i / 30)!.withValues(alpha: 0.85), s * 0.006));
    }
  }
  for (final (wd, hgt, col) in [(0.26, 0.32, Color(0xFF26A69A)), (0.2, 0.25, Color(0xFFC0CA33)), (0.14, 0.18, Color(0xFF1E88E5)), (0.08, 0.1, Color(0xFF1A237E))]) {
    c.drawOval(Rect.fromCenter(center: eye.translate(0, -s * 0.02), width: s * wd, height: s * hgt), Art.fill(col));
  }
  // Flute.
  c.save();
  c.translate(a.at(0.62, 0.62).dx, a.at(0, 0.62).dy);
  c.rotate(-0.5);
  c.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: s * 0.6, height: s * 0.045), Radius.circular(s * 0.02)), Art.fill(const Color(0xFFC9A227)));
  for (var i = 0; i < 6; i++) {
    c.drawCircle(Offset(s * (-0.14 + i * 0.07), 0), s * 0.011, Art.fill(const Color(0xFF5D4037)));
  }
  for (final x in [-0.27, 0.27]) {
    c.drawRect(Rect.fromCenter(center: Offset(s * x, 0), width: s * 0.02, height: s * 0.05), Art.fill(const Color(0xFFD32F2F)));
  }
  c.restore();
  // Butter pot.
  final o = a.at(0.72, 0.88);
  pot(a, o, s * 0.12, const Color(0xFF8D4A2B), band: _white);
  c.drawOval(Rect.fromCenter(center: o.translate(0, -s * 0.15), width: s * 0.17, height: s * 0.08), Art.fill(const Color(0xFFFFF8E1)));
}

void ganeshChaturthi(Art a) {
  final c = a.c, s = a.s(1), o = a.at(0.5, 0.52);
  a.sun(o.translate(0, -s * 0.04), s * 0.3, const Color(0xFFFFF3E0), rays: 20);
  const skin = Color(0xFFFF8A65), dark = Color(0xFFD84315);
  // Ears.
  for (final side in [-1.0, 1.0]) {
    final flap = 0.05 * a.wave(2, side);
    c.save();
    c.translate(o.dx + side * s * 0.17, o.dy - s * 0.04);
    c.rotate(side * (0.15 + flap));
    c.drawOval(Rect.fromCenter(center: Offset(side * s * 0.12, 0), width: s * 0.3, height: s * 0.4), Art.fill(skin));
    c.drawOval(Rect.fromCenter(center: Offset(side * s * 0.12, 0), width: s * 0.18, height: s * 0.27), Art.fill(const Color(0xFFFFAB91)));
    c.restore();
  }
  // Head and trunk.
  c.drawOval(Rect.fromCenter(center: o, width: s * 0.4, height: s * 0.42), Art.fill(skin));
  final trunk = Path()
    ..moveTo(o.dx, o.dy + s * 0.02)
    ..cubicTo(o.dx, o.dy + s * 0.26, o.dx - s * 0.04, o.dy + s * 0.34, o.dx + s * 0.1, o.dy + s * 0.34)
    ..cubicTo(o.dx + s * 0.19, o.dy + s * 0.34, o.dx + s * 0.17, o.dy + s * 0.22, o.dx + s * 0.11, o.dy + s * 0.25);
  c.drawPath(trunk, Art.line(skin, s * 0.12));
  for (final y in [0.14, 0.2, 0.26]) {
    c.drawLine(o.translate(-s * 0.04, s * y), o.translate(s * 0.04, s * y), Art.line(dark.withValues(alpha: 0.35), s * 0.008));
  }
  for (final side in [-1.0, 1.0]) {
    c.drawCircle(o.translate(side * s * 0.09, -s * 0.03), s * 0.022, Art.fill(const Color(0xFF3E2723)));
    a.leaf(o.translate(side * s * 0.1, s * 0.1), o.translate(side * s * 0.19, s * 0.17), _white, fat: 0.3);
  }
  // Crown and mark.
  c.drawPath(
      Path()
        ..moveTo(o.dx - s * 0.15, o.dy - s * 0.16)
        ..lineTo(o.dx - s * 0.12, o.dy - s * 0.32)
        ..lineTo(o.dx - s * 0.05, o.dy - s * 0.24)
        ..lineTo(o.dx, o.dy - s * 0.38)
        ..lineTo(o.dx + s * 0.05, o.dy - s * 0.24)
        ..lineTo(o.dx + s * 0.12, o.dy - s * 0.32)
        ..lineTo(o.dx + s * 0.15, o.dy - s * 0.16)
        ..close(),
      Art.fill(_gold));
  c.drawCircle(o.translate(0, -s * 0.38), s * 0.022, Art.fill(const Color(0xFFD32F2F)));
  c.drawCircle(o.translate(0, -s * 0.1), s * 0.02, Art.fill(const Color(0xFFD32F2F)));
  // Sweets (modak) and hibiscus.
  for (final (x, k) in [(0.16, 1.0), (0.29, 0.8), (0.74, 0.8), (0.86, 1.0)]) {
    final p = a.at(x, 0.97), r = s * 0.06 * k;
    c.drawPath(Path()..moveTo(p.dx - r, p.dy)..quadraticBezierTo(p.dx - r, p.dy - r * 1.1, p.dx, p.dy - r * 1.7)..quadraticBezierTo(p.dx + r, p.dy - r * 1.1, p.dx + r, p.dy)..close(), Art.fill(const Color(0xFFFFF8E1)));
    for (final dx in [-0.45, 0.0, 0.45]) {
      c.drawLine(p.translate(r * dx, 0), p.translate(r * dx * 0.2, -r * 1.5), Art.line(const Color(0xFFD7B98A), 1));
    }
  }
  a.flower(a.at(0.5, 1.0), s * 0.07, const Color(0xFFD32F2F), _gold, petals: 5, rot: a.t * tau / 5);
}

/// Fewer ambient particles in the small dashboard header.
int compactCount(Art a, int n) => a.compact ? (n / 2.5).ceil() : n;
