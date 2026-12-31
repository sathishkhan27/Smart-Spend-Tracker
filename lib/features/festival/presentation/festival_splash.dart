import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../../core/widgets/app_logo.dart';
import '../../workspace/domain/workspace.dart';
import '../data/festival_logo.dart';
import '../data/festival_providers.dart';
import '../data/festival_wishes.dart';
import '../domain/festival.dart';
import 'festival_artwork.dart';

/// Text style for greetings: generous line height so Tamil vowel signs are
/// never clipped; falls back to the system Tamil font.
TextStyle festivalText(Color color, double size, {FontWeight weight = FontWeight.w700, double height = 1.4}) => TextStyle(
      color: color,
      fontSize: size,
      fontWeight: weight,
      height: height,
      letterSpacing: 0,
      fontFamilyFallback: const ['Noto Sans Tamil', 'Lohit Tamil', 'sans-serif'],
      decoration: TextDecoration.none,
    );

/// Full-screen festival greeting: the festival's own artwork with the
/// greeting in the user's language.
class FestivalSplashView extends StatefulWidget {
  const FestivalSplashView({super.key, required this.festival, required this.language, this.also = const []});

  final FestivalOccurrence festival;
  final FestivalLanguage language;

  /// Other festivals on the same day (shown as a small line).
  final List<FestivalOccurrence> also;

  @override
  State<FestivalSplashView> createState() => _FestivalSplashViewState();
}

class _FestivalSplashViewState extends State<FestivalSplashView> with SingleTickerProviderStateMixin {
  late final _intro = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _intro.value = 1;
    } else if (_intro.value == 0 && !_intro.isAnimating) {
      _intro.forward();
    }
  }

  @override
  void dispose() {
    _intro.dispose();
    super.dispose();
  }

  Widget _in(double from, double to, Widget child) {
    final a = CurvedAnimation(parent: _intro, curve: Interval(from, to, curve: Curves.easeOutCubic));
    return FadeTransition(opacity: a, child: SlideTransition(position: Tween(begin: const Offset(0, 0.25), end: Offset.zero).animate(a), child: child));
  }

  @override
  Widget build(BuildContext context) {
    final f = widget.festival, l = widget.language, p = f.palette, on = p.onBackground;
    final alt = f.greetingAlt(l);
    final pad = MediaQuery.paddingOf(context);
    return Material(
      color: p.top,
      child: Stack(fit: StackFit.expand, children: [
        FestivalArtwork(festival: f, imageUrl: f.splashImageUrl),
        // Soft band behind the words so they read on any artwork.
        Align(
          alignment: Alignment.bottomCenter,
          child: FractionallySizedBox(
            heightFactor: 0.5,
            widthFactor: 1,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [p.bottom.withValues(alpha: 0), p.bottom.withValues(alpha: 0.88), p.bottom.withValues(alpha: 0.96)],
                  stops: const [0, 0.42, 1],
                ),
              ),
            ),
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(28, pad.top + 12, 28, pad.bottom + 22),
          child: Column(children: [
            const Spacer(flex: 14),
            _in(0.1, 0.6, Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
              decoration: BoxDecoration(
                color: p.accent.withValues(alpha: p.lightBackground ? 0.16 : 0.22),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: p.accent.withValues(alpha: 0.6)),
              ),
              child: Text(f.name(l), style: festivalText(on, 13, weight: FontWeight.w700, height: 1.3)),
            )),
            const SizedBox(height: 14),
            _in(0.2, 0.75, FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(f.greeting(l), textAlign: TextAlign.center, style: festivalText(on, 30, weight: FontWeight.w800, height: 1.35)),
            )),
            if (alt != null && alt != f.greeting(l)) ...[
              const SizedBox(height: 2),
              _in(0.3, 0.8, Text(alt, textAlign: TextAlign.center, style: festivalText(p.lightBackground ? p.accent : p.accent, 19, weight: FontWeight.w800, height: 1.3))),
            ],
            const SizedBox(height: 12),
            _in(0.4, 0.95, Text(f.wish(l), textAlign: TextAlign.center, style: festivalText(on.withValues(alpha: 0.86), 15, weight: FontWeight.w500, height: 1.55))),
            if (l == FestivalLanguage.both) ...[
              const SizedBox(height: 4),
              _in(0.45, 1, Text(f.fill(f.text.wishEn), textAlign: TextAlign.center, style: festivalText(on.withValues(alpha: 0.7), 13, weight: FontWeight.w500, height: 1.45))),
            ],
            if (widget.also.isNotEmpty) ...[
              const SizedBox(height: 10),
              _in(0.5, 1, Text('${l == FestivalLanguage.english ? 'Also today' : 'இன்றும்'}: ${widget.also.map((o) => o.name(l)).join(' · ')}',
                  textAlign: TextAlign.center, style: festivalText(on.withValues(alpha: 0.7), 12, weight: FontWeight.w600))),
            ],
            const Spacer(flex: 2),
            _in(0.5, 1, Row(mainAxisSize: MainAxisSize.min, children: [
              const AppLogo(size: 26, shadow: false),
              const SizedBox(width: 8),
              Text('Smart Spend', style: festivalText(on.withValues(alpha: 0.8), 13, weight: FontWeight.w700, height: 1.2)),
            ])),
          ]),
        ),
      ]),
    );
  }
}

/// Shows the festival greeting over the app for a moment when it opens on a
/// festival day (once per launch; tap to skip). On a normal day this adds
/// nothing and the app's own splash is unchanged.
class FestivalSplashGate extends ConsumerStatefulWidget {
  const FestivalSplashGate({super.key, required this.child, this.duration = const Duration(milliseconds: 2800)});
  final Widget child;
  final Duration duration;

  @override
  ConsumerState<FestivalSplashGate> createState() => _FestivalSplashGateState();
}

class _FestivalSplashGateState extends ConsumerState<FestivalSplashGate> with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  late final AnimationController _fade;
  FestivalOccurrence? _showing;
  List<FestivalOccurrence> _also = const [];

  @override
  void initState() {
    super.initState();
    // Created here (not lazily): a lazy controller would first be built in
    // dispose() on a normal day, when no ticker may be created.
    _fade = AnimationController(vsync: this, duration: const Duration(milliseconds: 450), value: 1);
    WidgetsBinding.instance.addObserver(this);
    final active = ref.read(activeFestivalsProvider);
    if (active.isNotEmpty) {
      _showing = active.first;
      _also = active.skip(1).take(2).toList();
      Future.delayed(widget.duration, _dismiss);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _refreshConfig());
    // Festive ring + emblem on every in-app logo (null on a normal day).
    AppLogo.decoration.value = logoDecorationFor(ref.read(activeFestivalProvider));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _fade.dispose();
    super.dispose();
  }

  /// Back in the foreground: a festival may have started or ended.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // The home-screen icon is switched while the app is in the background,
    // where the change can't disturb what the user is doing.
    if (state == AppLifecycleState.paused) {
      ref.read(launcherIconServiceProvider).apply(ref.read(desiredLauncherIconProvider));
      return;
    }
    if (state != AppLifecycleState.resumed) return;
    ref.read(festivalDayProvider.notifier).recheck();
    _refreshConfig();
  }

  void _refreshConfig() {
    if (!mounted) return;
    // The configuration is readable once signed in; at most one read / 12 h.
    if (ref.read(authStateProvider).value == null) return;
    ref.read(festivalConfigProvider.notifier).refresh().whenComplete(_syncWishes);
  }

  /// Push topic + local fallback for the next festival wish.
  void _syncWishes() {
    if (mounted) ref.read(festivalWishSyncProvider)();
  }

  Future<void> _dismiss() async {
    if (!mounted || _showing == null) return;
    await _fade.reverse();
    if (mounted) setState(() => _showing = null);
  }

  @override
  Widget build(BuildContext context) {
    // Sign-in completes after launch: fetch the configuration then.
    ref.listen(authStateProvider, (prev, next) {
      if (prev?.value == null && next.value != null) _refreshConfig();
    });
    // The in-app logo follows the festival of the day (and returns to normal after it).
    ref.listen(activeFestivalProvider, (_, f) => AppLogo.decoration.value = logoDecorationFor(f));
    // Wishes follow the notification preference as soon as the profile loads or changes.
    ref.listen(profileProvider.select((p) => p.value?.notificationPrefs[NotificationPrefKeys.festivalWishes]), (_, __) => _syncWishes());
    ref.listen(profileProvider.select((p) => p.value?.uid), (_, uid) {
      if (uid != null) _syncWishes();
    });
    final f = _showing;
    return Stack(children: [
      widget.child,
      if (f != null)
        Positioned.fill(
          child: FadeTransition(
            opacity: _fade,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _dismiss,
              child: FestivalSplashView(festival: f, language: ref.watch(festivalSettingsProvider).language, also: _also),
            ),
          ),
        ),
    ]);
  }
}
