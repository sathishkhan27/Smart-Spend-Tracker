import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/festival_providers.dart';
import '../domain/festival.dart';
import '../domain/festival_catalog.dart';
import 'festival_artwork.dart';
import 'festival_splash.dart';

/// Dashboard header for a festival day: the festival's artwork, colours and
/// greeting. Renders nothing on a normal day, so the dashboard is unchanged.
class FestivalHeader extends ConsumerWidget {
  const FestivalHeader({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final active = ref.watch(activeFestivalsProvider);
    if (active.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 2, 20, 12),
      child: FestivalHeaderCard(
        festival: active.first,
        also: active.skip(1).take(2).toList(),
        language: ref.watch(festivalSettingsProvider).language,
      ),
    );
  }
}

/// How the card is composed. Each festival gets a fixed combination of
/// illustration side and frame, on top of its own artwork and colours.
enum _Frame { soft, outlined, ribbon }

class FestivalHeaderCard extends StatelessWidget {
  const FestivalHeaderCard({
    super.key,
    required this.festival,
    required this.language,
    this.also = const [],
    this.animate = true,
  });

  final FestivalOccurrence festival;
  final FestivalLanguage language;
  final List<FestivalOccurrence> also;
  final bool animate;

  static const height = 132.0;

  @override
  Widget build(BuildContext context) {
    final f = festival, l = language, p = f.palette, on = p.onBackground;
    final index = FestivalCatalog.all.indexWhere((d) => d.id == f.def.sceneId);
    final artRight = index.isEven;
    final frame = _Frame.values[(index < 0 ? 0 : index) % _Frame.values.length];
    final radius = BorderRadius.circular(frame == _Frame.outlined ? 28 : 22);
    final sub = l == FestivalLanguage.both ? f.fill(f.text.greetEn) : f.wish(l);
    final extra = also.isEmpty
        ? null
        : '${l == FestivalLanguage.english ? 'Also today' : 'இன்றும்'}: ${also.map((o) => o.name(l)).join(' · ')}';

    return Semantics(
      label: '${f.greeting(l)} ${f.wish(l)}',
      button: true,
      child: GestureDetector(
        onTap: () => _open(context),
        child: Container(
          height: height,
          decoration: BoxDecoration(
            borderRadius: radius,
            border: frame == _Frame.outlined
                ? Border.all(color: p.accent, width: 1.6)
                : null,
            boxShadow: [
              BoxShadow(
                color: p.bottom.withValues(alpha: 0.35),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: radius,
            child: Stack(
              fit: StackFit.expand,
              children: [
                FestivalArtwork(
                  festival: f,
                  layout: artRight
                      ? ArtLayout.headerRight
                      : ArtLayout.headerLeft,
                  imageUrl: f.headerImageUrl,
                  animate: animate,
                ),
                // Colour wash on the text side so the greeting stays readable.
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: artRight
                          ? Alignment.centerLeft
                          : Alignment.centerRight,
                      end: artRight
                          ? Alignment.centerRight
                          : Alignment.centerLeft,
                      colors: [
                        p.top.withValues(alpha: 0.94),
                        p.top.withValues(alpha: 0.8),
                        p.top.withValues(alpha: 0),
                      ],
                      stops: const [0, 0.5, 0.78],
                    ),
                  ),
                ),
                if (frame == _Frame.ribbon)
                  Align(
                    alignment: artRight
                        ? Alignment.centerLeft
                        : Alignment.centerRight,
                    child: Container(width: 5, color: p.accent),
                  ),
                Align(
                  alignment: artRight
                      ? Alignment.centerLeft
                      : Alignment.centerRight,
                  child: FractionallySizedBox(
                    widthFactor: 0.64,
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        artRight ? 18 : 6,
                        12,
                        artRight ? 6 : 18,
                        12,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: artRight
                            ? CrossAxisAlignment.start
                            : CrossAxisAlignment.end,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: p.accent.withValues(
                                alpha: p.lightBackground ? 0.18 : 0.26,
                              ),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Text(
                              f.name(l),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: festivalText(
                                on,
                                11,
                                weight: FontWeight.w700,
                                height: 1.3,
                              ),
                            ),
                          ),
                          const SizedBox(height: 5),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: artRight
                                ? Alignment.centerLeft
                                : Alignment.centerRight,
                            child: Text(
                              f.greeting(l),
                              maxLines: 1,
                              style: festivalText(
                                on,
                                17,
                                weight: FontWeight.w800,
                                height: 1.35,
                              ),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            extra ?? sub,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            textAlign: artRight
                                ? TextAlign.left
                                : TextAlign.right,
                            style: festivalText(
                              on.withValues(alpha: 0.82),
                              12,
                              weight: FontWeight.w500,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Tap: the full greeting.
  void _open(BuildContext context) {
    showGeneralDialog<void>(
      context: context,
      useRootNavigator: true,
      barrierDismissible: true,
      barrierLabel: 'Close',
      transitionDuration: const Duration(milliseconds: 300),
      transitionBuilder: (_, a, __, child) =>
          FadeTransition(opacity: a, child: child),
      pageBuilder: (ctx, _, __) => GestureDetector(
        onTap: () => Navigator.of(ctx, rootNavigator: true).pop(),
        child: FestivalSplashView(
          festival: festival,
          language: language,
          also: also,
        ),
      ),
    );
  }
}

/// Festival artwork and greeting as the background of the home top section,
/// merged with the app bar: the art runs behind the status bar, logo and
/// buttons; the greeting sits below them. [topInset] is the height taken by
/// the status bar and toolbar.
class FestivalBanner extends StatelessWidget {
  const FestivalBanner({
    super.key,
    required this.festival,
    required this.language,
    required this.topInset,
    this.also = const [],
  });

  final FestivalOccurrence festival;
  final FestivalLanguage language;
  final double topInset;
  final List<FestivalOccurrence> also;

  /// Height of the greeting area under the toolbar.
  static const greetingHeight = 116.0;

  @override
  Widget build(BuildContext context) {
    final f = festival, l = language, p = f.palette, on = p.onBackground;
    final sub = l == FestivalLanguage.both ? f.fill(f.text.greetEn) : f.wish(l);
    final extra = also.isEmpty
        ? null
        : '${l == FestivalLanguage.english ? 'Also today' : 'இன்றும்'}: ${also.map((o) => o.name(l)).join(' · ')}';
    return Semantics(
      label: '${f.greeting(l)} ${f.wish(l)}',
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(28)),
        child: Stack(
          fit: StackFit.expand,
          children: [
            FestivalArtwork(
              festival: f,
              layout: ArtLayout.banner,
              imageUrl: f.headerImageUrl,
            ),
            // Washes: across the toolbar (so the logo row reads) and along the
            // greeting side.
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    p.top.withValues(alpha: 0.9),
                    p.top.withValues(alpha: 0.55),
                    p.top.withValues(alpha: 0),
                  ],
                  stops: [0, topInset / (topInset + greetingHeight), 1],
                ),
              ),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    p.top.withValues(alpha: 0.85),
                    p.top.withValues(alpha: 0.5),
                    p.top.withValues(alpha: 0),
                  ],
                  stops: const [0, 0.45, 0.72],
                ),
              ),
            ),
            Positioned(
              left: 20,
              right: 0,
              bottom: 0,
              height: greetingHeight,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => FestivalHeaderCard(
                  festival: f,
                  language: l,
                  also: also,
                )._open(context),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: FractionallySizedBox(
                    widthFactor: 0.58,
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: p.accent.withValues(
                              alpha: p.lightBackground ? 0.18 : 0.26,
                            ),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            f.name(l),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: festivalText(
                              on,
                              11,
                              weight: FontWeight.w700,
                              height: 1.3,
                            ),
                          ),
                        ),
                        const SizedBox(height: 5),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            f.greeting(l),
                            maxLines: 1,
                            style: festivalText(
                              on,
                              19,
                              weight: FontWeight.w800,
                              height: 1.35,
                            ),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          extra ?? sub,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: festivalText(
                            on.withValues(alpha: 0.84),
                            12,
                            weight: FontWeight.w500,
                            height: 1.4,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
