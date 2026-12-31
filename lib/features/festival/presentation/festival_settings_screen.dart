import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/common.dart';
import '../data/festival_providers.dart';
import '../data/festival_wishes.dart';
import '../domain/festival.dart';
import 'festival_header.dart';
import 'festival_splash.dart';

/// Profile → Festival themes: turn festival splash / header on or off,
/// choose the greeting language, see what's coming, and preview every
/// festival's design.
class FestivalSettingsScreen extends ConsumerStatefulWidget {
  const FestivalSettingsScreen({super.key});

  @override
  ConsumerState<FestivalSettingsScreen> createState() => _FestivalSettingsScreenState();
}

class _FestivalSettingsScreenState extends ConsumerState<FestivalSettingsScreen> {
  bool _refreshing = false;

  Future<void> _save(FestivalSettings s) async {
    await ref.read(festivalSettingsProvider.notifier).save(s);
    await ref.read(festivalWishSyncProvider)();
  }

  Future<void> _refresh() async {
    setState(() => _refreshing = true);
    await ref.read(festivalConfigProvider.notifier).refresh(force: true);
    await ref.read(festivalWishSyncProvider)();
    if (!mounted) return;
    setState(() => _refreshing = false);
    showSnack(context, 'Festival calendar is up to date');
  }

  void _preview(FestivalOccurrence f) {
    final lang = ref.read(festivalSettingsProvider).language;
    showGeneralDialog<void>(
      context: context,
      useRootNavigator: true,
      barrierDismissible: true,
      barrierLabel: 'Close',
      transitionDuration: const Duration(milliseconds: 300),
      transitionBuilder: (_, a, __, child) => FadeTransition(opacity: a, child: child),
      pageBuilder: (ctx, _, __) => GestureDetector(
        onTap: () => Navigator.of(ctx, rootNavigator: true).pop(),
        child: FestivalSplashView(festival: f, language: lang),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(festivalSettingsProvider);
    final cal = ref.watch(festivalCalendarProvider);
    final today = ref.watch(festivalDayProvider);
    final active = cal.activeOn(today);
    final upcoming = cal.upcoming(plusOneDay(today), limit: 6);
    // One design per festival: this year's date, or the next one that has a date.
    final all = <String, FestivalOccurrence>{};
    for (final y in [today.year, today.year + 1]) {
      for (final o in cal.occurrences(y)) {
        all.putIfAbsent(o.id, () => o);
      }
    }
    final lang = settings.language;

    return Scaffold(
      appBar: AppBar(title: const Text('Festival themes')),
      body: ListView(padding: const EdgeInsets.fromLTRB(20, 12, 20, 40), children: [
        AppCard(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: SwitchListTile(
            value: settings.enabled,
            onChanged: (v) => _save(settings.copyWith(enabled: v)),
            secondary: const Icon(Icons.celebration_outlined),
            title: const Text('Festival splash and home header', style: TextStyle(fontWeight: FontWeight.w600)),
            subtitle: const Text('Shown only on festival days; the normal look returns afterwards'),
          ),
        ),
        if (defaultTargetPlatform == TargetPlatform.android) ...[
          const SizedBox(height: 10),
          AppCard(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: SwitchListTile(
              value: settings.launcherIcon,
              onChanged: settings.enabled ? (v) => _save(settings.copyWith(launcherIcon: v)) : null,
              secondary: const Icon(Icons.app_shortcut_outlined),
              title: const Text('Festive home-screen icon', style: TextStyle(fontWeight: FontWeight.w600)),
              subtitle: const Text(
                  'On Pongal, Tamil New Year, Deepavali, Eid, Christmas and New Year the app icon changes, then returns. '
                  'Some phones move or remove the home-screen shortcut when the icon changes.'),
            ),
          ),
        ],
        const SizedBox(height: 16),
        Text('Greeting language', style: context.text.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        SegmentedButton<FestivalLanguage>(
          segments: [for (final l in FestivalLanguage.values) ButtonSegment(value: l, label: Text(l.label))],
          selected: {lang},
          showSelectedIcon: false,
          onSelectionChanged: (s) => _save(settings.copyWith(language: s.first)),
        ),
        const SizedBox(height: 20),
        Text('Today', style: context.text.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        if (active.isEmpty)
          AppCard(
            padding: const EdgeInsets.all(16),
            child: Text('No festival today — the app has its normal look.', style: context.text.bodyMedium?.copyWith(color: context.secondaryText)),
          )
        else
          FestivalHeaderCard(festival: active.first, also: active.skip(1).take(2).toList(), language: lang),
        const SizedBox(height: 20),
        Row(children: [
          Expanded(child: Text('Coming up', style: context.text.titleSmall?.copyWith(fontWeight: FontWeight.w700))),
          TextButton.icon(
            onPressed: _refreshing ? null : _refresh,
            icon: _refreshing ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.refresh_rounded, size: 18),
            label: const Text('Update calendar'),
          ),
        ]),
        AppCard(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(children: [
            for (final o in upcoming)
              ListTile(
                dense: true,
                onTap: () => _preview(o),
                leading: CircleAvatar(radius: 16, backgroundColor: o.palette.bottom, child: Icon(Icons.celebration_rounded, size: 16, color: o.palette.accent)),
                title: Text(o.name(lang == FestivalLanguage.english ? lang : FestivalLanguage.tamil), style: festivalText(context.text.bodyMedium?.color ?? AppColors.textPrimary, 14, weight: FontWeight.w600)),
                subtitle: Text(
                  '${o.text.nameEn} · ${o.days > 1 ? '${Fmt.shortDate(o.start)} – ${Fmt.date(o.end)}' : Fmt.date(o.start)}${o.provisional ? ' · date to be confirmed' : ''}',
                  style: context.text.labelSmall?.copyWith(color: context.secondaryText),
                ),
                trailing: const Icon(Icons.chevron_right_rounded, size: 18),
              ),
          ]),
        ),
        const SizedBox(height: 20),
        Text('All festival designs', style: context.text.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 4),
        Text('Tap one to preview its full-screen greeting.', style: context.text.bodySmall?.copyWith(color: context.secondaryText)),
        const SizedBox(height: 10),
        for (final o in all.values) ...[
          // Static (not animated) in the list, to stay light while scrolling.
          GestureDetector(onTap: () => _preview(o), child: AbsorbPointer(child: FestivalHeaderCard(festival: o, language: lang, animate: false))),
          const SizedBox(height: 12),
        ],
        Text(
          'Lunar festival dates (marked "to be confirmed") follow the official announcement and can be corrected without an app update.',
          style: context.text.bodySmall?.copyWith(color: context.secondaryText, height: 1.4),
        ),
      ]),
    );
  }
}

DateTime plusOneDay(DateTime d) => DateTime(d.year, d.month, d.day + 1);
