import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Festive dressing for the logo on a festival day. With [asset] the logo is
/// that picture — the very same one used for the festival's home-screen icon
/// (the app logo on a festive background with an emblem). Without it, the
/// usual logo gets a coloured ring and a small emblem in the corner.
class LogoDecoration {
  const LogoDecoration({required this.ring, required this.badge, required this.onBadge, required this.icon, this.asset});

  /// Festival home-screen icon picture, e.g. assets/brand/festival/pongal.png.
  final String? asset;
  final Color ring;
  final Color badge;
  final Color onBadge;
  final IconData icon;

  @override
  bool operator ==(Object other) =>
      other is LogoDecoration && other.ring == ring && other.badge == badge && other.onBadge == onBadge && other.icon == icon && other.asset == asset;

  @override
  int get hashCode => Object.hash(ring, badge, onBadge, icon, asset);
}

/// Brand mark: the wallet app icon (assets/brand/logo.png), shown as a
/// rounded tile. Launcher icons are generated from the same source by
/// tool/make_icons.py.
///
/// On a festival day [decoration] is set (by the festival module) and every
/// logo in the app gains a ring and an emblem; on a normal day it is null
/// and the logo is drawn exactly as usual.
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.size = 44, this.shadow = true});
  final double size;
  final bool shadow;

  static final ValueNotifier<LogoDecoration?> decoration = ValueNotifier(null);

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<LogoDecoration?>(
        valueListenable: decoration,
        builder: (context, deco, _) {
          // Same picture as the festival home-screen icon.
          if (deco?.asset != null) return _plain(context, deco!.asset!);
          final logo = _plain(context);
          if (deco == null) return logo;
          final b = (size * 0.42).clamp(12.0, 44.0);
          return SizedBox(
            width: size,
            height: size,
            child: Stack(clipBehavior: Clip.none, children: [
              logo,
              // Ring just outside the tile.
              Positioned.fill(
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(size * 0.24),
                      border: Border.all(color: deco.ring, width: (size * 0.045).clamp(1.5, 4.0), strokeAlign: BorderSide.strokeAlignOutside),
                    ),
                  ),
                ),
              ),
              Positioned(
                right: -b * 0.28,
                bottom: -b * 0.28,
                child: Container(
                  width: b,
                  height: b,
                  decoration: BoxDecoration(color: deco.badge, shape: BoxShape.circle, border: Border.all(color: deco.ring, width: (b * 0.09).clamp(1.0, 3.0))),
                  child: Icon(deco.icon, size: b * 0.6, color: deco.onBadge),
                ),
              ),
            ]),
          );
        },
      );

  Widget _plain(BuildContext context, [String asset = 'assets/brand/logo.png']) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(size * 0.24),
          boxShadow: shadow
              ? [BoxShadow(color: AppColors.navy.withValues(alpha: 0.18), blurRadius: size * 0.3, offset: Offset(0, size * 0.1))]
              : null,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(size * 0.24),
          // Decode at display size instead of the full 512px asset.
          child: Image.asset(
            asset,
            fit: BoxFit.cover,
            // If a festival picture is missing, fall back to the usual logo.
            errorBuilder: (_, _, _) => Image.asset('assets/brand/logo.png', fit: BoxFit.cover),
            filterQuality: FilterQuality.medium,
            cacheWidth: (size * MediaQuery.devicePixelRatioOf(context)).round(),
          ),
        ),
      );
}

/// Logo + "Smart Spend" wordmark (optional "TRACKER" tagline).
class AppWordmark extends StatelessWidget {
  const AppWordmark({super.key, this.logoSize = 40, this.light = false, this.tagline = true, this.fontSize = 19});
  final double logoSize;
  final bool light;
  final bool tagline;
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final main = light ? Colors.white : (Theme.of(context).brightness == Brightness.dark ? Colors.white : AppColors.navy);
    final accent = light ? AppColors.mint : AppColors.blue;
    return Row(mainAxisSize: MainAxisSize.min, children: [
      AppLogo(size: logoSize),
      SizedBox(width: logoSize * 0.28),
      Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
        Text.rich(
          TextSpan(children: [
            TextSpan(text: 'Smart', style: TextStyle(color: main)),
            TextSpan(text: 'Spend', style: TextStyle(color: accent)),
          ]),
          style: TextStyle(fontSize: fontSize, fontWeight: FontWeight.w800, letterSpacing: -0.4, height: 1.1),
        ),
        if (tagline)
          Text(
            'TRACKER',
            style: TextStyle(
              fontSize: fontSize * 0.5,
              fontWeight: FontWeight.w600,
              letterSpacing: fontSize * 0.22,
              color: main.withValues(alpha: 0.6),
              height: 1.3,
            ),
          ),
      ]),
    ]);
  }
}
