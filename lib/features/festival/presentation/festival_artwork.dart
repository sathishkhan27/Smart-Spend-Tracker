import 'package:flutter/material.dart';

import '../domain/festival.dart';
import 'art_kit.dart';
import 'scenes_a.dart' as sa;
import 'scenes_b.dart' as sb;

/// One illustration per festival id.
const Map<String, Scene> festivalScenes = {
  'pongal': sa.pongal,
  'mattu_pongal': sa.mattuPongal,
  'kaanum_pongal': sa.kaanumPongal,
  'tamil_new_year': sa.tamilNewYear,
  'chithirai': sa.chithirai,
  'aadi_perukku': sa.aadiPerukku,
  'deepavali': sa.deepavali,
  'karthigai_deepam': sa.karthigaiDeepam,
  'republic_day': sa.republicDay,
  'maha_shivaratri': sa.mahaShivaratri,
  'holi': sa.holi,
  'ugadi': sa.ugadi,
  'vishu': sa.vishu,
  'raksha_bandhan': sa.rakshaBandhan,
  'independence_day': sa.independenceDay,
  'janmashtami': sa.janmashtami,
  'ganesh_chaturthi': sa.ganeshChaturthi,
  'onam': sb.onam,
  'navratri': sb.navratri,
  'gandhi_jayanti': sb.gandhiJayanti,
  'dussehra': sb.dussehra,
  'diwali': sb.diwali,
  'ramadan': sb.ramadan,
  'eid_al_fitr': sb.eidAlFitr,
  'eid_al_adha': sb.eidAlAdha,
  'muharram': sb.muharram,
  'milad_un_nabi': sb.miladUnNabi,
  'good_friday': sb.goodFriday,
  'easter': sb.easter,
  'christmas': sb.christmas,
  'new_years_eve': sb.newYearsEve,
  'new_year': sb.newYear,
  'valentines_day': sb.valentinesDay,
  'womens_day': sb.womensDay,
};

/// Where the main illustration sits.
enum ArtLayout {
  /// Full-screen splash: upper middle.
  splash,

  /// Dashboard header, illustration on the right / left.
  headerRight,
  headerLeft,

  /// Home top section merged with the app bar: illustration bottom-right,
  /// clear of the logo and buttons along the top.
  banner,
}

/// Animated artwork for a festival: the built-in illustration, or a remote
/// image when one is configured (falling back to the illustration while it
/// loads or if it fails).
class FestivalArtwork extends StatefulWidget {
  const FestivalArtwork({super.key, required this.festival, this.layout = ArtLayout.splash, this.imageUrl, this.animate = true});

  final FestivalOccurrence festival;
  final ArtLayout layout;
  final String? imageUrl;
  final bool animate;

  @override
  State<FestivalArtwork> createState() => _FestivalArtworkState();
}

class _FestivalArtworkState extends State<FestivalArtwork> with SingleTickerProviderStateMixin {
  late final _loop = AnimationController(vsync: this, duration: const Duration(seconds: 12), value: 0.3);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(FestivalArtwork old) {
    super.didUpdateWidget(old);
    _sync();
  }

  void _sync() {
    final run = widget.animate && !MediaQuery.disableAnimationsOf(context);
    if (run && !_loop.isAnimating) _loop.repeat();
    if (!run && _loop.isAnimating) _loop.stop();
  }

  @override
  void dispose() {
    _loop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final f = widget.festival;
    final painted = RepaintBoundary(
      child: CustomPaint(
        painter: FestivalScenePainter(scene: festivalScenes[f.def.sceneId], palette: f.palette, year: f.year, layout: widget.layout, t: _loop),
        size: Size.infinite,
      ),
    );
    final url = widget.imageUrl;
    if (url == null) return painted;
    return Stack(fit: StackFit.expand, children: [
      painted,
      Image.network(
        url,
        fit: BoxFit.cover,
        gaplessPlayback: true,
        // Missing / broken artwork: keep showing the built-in illustration.
        errorBuilder: (_, __, ___) => const SizedBox.shrink(),
        frameBuilder: (_, child, frame, sync) => AnimatedOpacity(opacity: frame == null && !sync ? 0 : 1, duration: const Duration(milliseconds: 300), child: child),
      ),
    ]);
  }
}

class FestivalScenePainter extends CustomPainter {
  FestivalScenePainter({required this.scene, required this.palette, required this.year, required this.layout, required this.t}) : super(repaint: t);

  final Scene? scene;
  final FestivalPalette palette;
  final int year;
  final ArtLayout layout;
  final Animation<double> t;

  /// The square the illustration is drawn in.
  static Rect stageFor(Size size, ArtLayout layout) {
    switch (layout) {
      case ArtLayout.splash:
        final side = (size.width * 0.8).clamp(0.0, size.height * 0.42);
        return Rect.fromLTWH((size.width - side) / 2, size.height * 0.11, side, side);
      case ArtLayout.headerRight:
      case ArtLayout.headerLeft:
        final side = size.height * 0.84;
        final left = layout == ArtLayout.headerRight ? size.width - side - size.height * 0.1 : size.height * 0.1;
        return Rect.fromLTWH(left, size.height * 0.06, side, side);
      case ArtLayout.banner:
        final side = (size.height * 0.6).clamp(0.0, size.width * 0.4);
        return Rect.fromLTWH(size.width - side - 14, size.height - side - 10, side, side);
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final art = Art(canvas, size, stageFor(size, layout), t.value, palette, compact: layout != ArtLayout.splash, year: year);
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    art.background();
    try {
      // An unknown scene keeps the plain festive gradient.
      (scene ?? _plain)(art);
    } catch (_) {
      // A drawing error must never break the screen.
    }
    canvas.restore();
  }

  static void _plain(Art a) {
    a.glow(a.at(0.5, 0.5), a.s(0.7), a.p.accent, 0.4);
    a.stars(18, a.p.onBackground.withValues(alpha: 0.8));
  }

  @override
  bool shouldRepaint(FestivalScenePainter old) => old.scene != scene || old.palette != palette || old.year != year || old.layout != layout;
}
