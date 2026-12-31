import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../data/festival_providers.dart';
import '../domain/festival.dart';
import '../domain/panchangam.dart';
import '../domain/tamil_calendar.dart';
import 'festival_header.dart';
import 'festival_splash.dart' show festivalText;

/// Date-range picker with the Tamil calendar: every day shows its Tamil
/// date, festival days are marked and listed, and quick ranges are one tap.
/// Returns the chosen range, or null when cancelled.
Future<DateTimeRange?> showTamilRangePicker(
  BuildContext context, {
  required DateTime firstDate,
  required DateTime lastDate,
  DateTimeRange? initialRange,
}) => showModalBottomSheet<DateTimeRange>(
  context: context,
  useRootNavigator: true,
  isScrollControlled: true,
  backgroundColor: Colors.transparent,
  builder: (_) => TamilRangePicker(
    firstDate: firstDate,
    lastDate: lastDate,
    initialRange: initialRange,
  ),
);

DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

class TamilRangePicker extends ConsumerStatefulWidget {
  const TamilRangePicker({
    super.key,
    required this.firstDate,
    required this.lastDate,
    this.initialRange,
  });
  final DateTime firstDate;
  final DateTime lastDate;
  final DateTimeRange? initialRange;

  @override
  ConsumerState<TamilRangePicker> createState() => _TamilRangePickerState();
}

class _TamilRangePickerState extends ConsumerState<TamilRangePicker> {
  late final DateTime _first = _day(widget.firstDate),
      _last = _day(widget.lastDate);
  late DateTime? _start = widget.initialRange == null
      ? null
      : _day(widget.initialRange!.start);
  late DateTime? _end = widget.initialRange == null
      ? null
      : _day(widget.initialRange!.end);
  late DateTime _month = DateTime((_end ?? _last).year, (_end ?? _last).month);

  /// Festival whose picture is shown under the days: set by tapping a
  /// festival day or a festival in the month's list.
  FestivalOccurrence? _preview;

  /// Day whose panchangam is shown: the last day tapped.
  late DateTime _focus = _end ?? _start ?? _last;

  /// Looks at a day that cannot be chosen (a future one): shows its
  /// panchangam and festival without changing the range.
  void _look(DateTime d) => setState(() {
    _focus = d;
    _show(ref.read(festivalCalendarProvider).primaryOn(d));
  });
  final _previewKey = GlobalKey();

  void _show(FestivalOccurrence? f) {
    _preview = f;
    if (f == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final c = _previewKey.currentContext;
      if (c != null && mounted) {
        Scrollable.ensureVisible(
          c,
          duration: const Duration(milliseconds: 250),
          alignment: 0.5,
        );
      }
    });
  }

  bool get _canPrev => DateTime(
    _month.year,
    _month.month,
  ).isAfter(DateTime(_first.year, _first.month));
  /// Future months can be browsed (to see festivals and the panchangam) up
  /// to the end of next year; only days up to [_last] can be chosen.
  late final DateTime _viewLast = DateTime(_last.year + 1, 12);
  bool get _canNext => DateTime(_month.year, _month.month).isBefore(_viewLast);

  void _go(int delta) {
    if ((delta < 0 && !_canPrev) || (delta > 0 && !_canNext)) return;
    setState(() {
      _month = DateTime(_month.year, _month.month + delta);
      // The day details belong to the month just left: hide them until a
      // day is tapped here.
      _preview = null;
    });
  }

  void _tap(DateTime d) {
    setState(() {
      _focus = d;
      _show(ref.read(festivalCalendarProvider).primaryOn(d));
      if (_start == null || _end != null) {
        _start = d;
        _end = null;
      } else if (d.isBefore(_start!)) {
        _start = d;
      } else {
        _end = d;
      }
    });
  }

  void _preset(DateTime from, DateTime to) {
    final a = from.isBefore(_first) ? _first : from,
        b = to.isAfter(_last) ? _last : to;
    setState(() {
      _start = a;
      _end = b;
      _focus = b;
      _month = DateTime(b.year, b.month);
    });
  }

  @override
  Widget build(BuildContext context) {
    final lang = ref.watch(festivalSettingsProvider).language;
    final cal = ref.watch(festivalCalendarProvider);
    final tamil = lang != FestivalLanguage.english;
    final dark = context.isDark;
    final surface = dark ? AppColors.darkCard : Colors.white;
    final ink = dark ? Colors.white : AppColors.textPrimary;
    final start = _start, end = _end ?? _start;
    final today = _last;
    // Day details show only while their day is in the month on screen.
    final focusHere = _focus.year == _month.year && _focus.month == _month.month;

    // Festivals in the month on screen (primary of each day), for marks and the list.
    final daysInMonth = DateTime(_month.year, _month.month + 1, 0).day;
    final marks = <int, FestivalOccurrence>{};
    for (var d = 1; d <= daysInMonth; d++) {
      final f = cal.primaryOn(DateTime(_month.year, _month.month, d));
      if (f != null) marks[d] = f;
    }
    final listed = <String, (int, FestivalOccurrence)>{};
    marks.forEach((d, f) => listed.putIfAbsent(f.key, () => (d, f)));

    final t1 = TamilCalendar.of(DateTime(_month.year, _month.month, 1)),
        t2 = TamilCalendar.of(DateTime(_month.year, _month.month, daysInMonth));
    final tamilMonths = t1.month == t2.month
        ? (tamil ? t1.monthTa : t1.monthEn)
        : '${tamil ? t1.monthTa : t1.monthEn} – ${tamil ? t2.monthTa : t2.monthEn}';

    String summary() {
      if (start == null) return 'Tap a start date';
      if (_end == null) return '${Fmt.date(start)}  ·  tap an end date';
      return '${Fmt.shortDate(start)} – ${Fmt.date(end!)}';
    }

    String tamilSummary() {
      if (start == null) {
        return tamil
            ? 'தொடக்க நாளைத் தேர்ந்தெடுக்கவும்'
            : 'Then tap an end date';
      }
      String t(DateTime d) {
        final x = TamilCalendar.of(d);
        return '${tamil ? x.monthTa : x.monthEn} ${x.day}';
      }

      final days = end!.difference(start).inDays + 1;
      return '${t(start)}${_end == null || end == start ? '' : ' – ${t(end)}'}  ·  $days ${tamil ? (days == 1 ? 'நாள்' : 'நாட்கள்') : (days == 1 ? 'day' : 'days')}';
    }

    final firstWeekday =
        DateTime(_month.year, _month.month, 1).weekday % 7; // Sunday = 0
    final rows = ((firstWeekday + daysInMonth) / 7).ceil();
    final weekdays = tamil
        ? TamilCalendar.weekdaysTa
        : const ['S', 'M', 'T', 'W', 'T', 'F', 'S'];

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.92,
      ),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      clipBehavior: Clip.antiAlias,
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // ---- Header: the chosen range, in both calendars.
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(22, 14, 14, 18),
              decoration: const BoxDecoration(gradient: AppColors.heroGradient),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.white38,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          tamil
                              ? 'நாட்களைத் தேர்ந்தெடுக்கவும்'
                              : 'Select dates',
                          style: festivalText(
                            Colors.white70,
                            12.5,
                            weight: FontWeight.w600,
                            height: 1.3,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(
                          Icons.close_rounded,
                          color: Colors.white70,
                        ),
                        tooltip: 'Close',
                        visualDensity: VisualDensity.compact,
                      ),
                    ],
                  ),
                  Text(
                    summary(),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                      height: 1.25,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    tamilSummary(),
                    style: festivalText(
                      AppColors.mint,
                      13,
                      weight: FontWeight.w600,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: Column(
                  children: [
                    // ---- Quick ranges.
                    SizedBox(
                      height: 34,
                      child: ListView(
                        scrollDirection: Axis.horizontal,
                        children: [
                          for (final (label, from, to) in [
                            ('Today', today, today),
                            (
                              'Last 7 days',
                              DateTime(today.year, today.month, today.day - 6),
                              today,
                            ),
                            (
                              'Last 30 days',
                              DateTime(today.year, today.month, today.day - 29),
                              today,
                            ),
                            (
                              'This month',
                              DateTime(today.year, today.month),
                              today,
                            ),
                            (
                              'Last month',
                              DateTime(today.year, today.month - 1),
                              DateTime(today.year, today.month, 0),
                            ),
                            ('This year', DateTime(today.year), today),
                          ])
                            Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: ActionChip(
                                label: Text(label),
                                onPressed: () => _preset(from, to),
                                visualDensity: VisualDensity.compact,
                                labelStyle: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color:
                                      _start ==
                                              _day(
                                                from.isBefore(_first)
                                                    ? _first
                                                    : from,
                                              ) &&
                                          _end == _day(to)
                                      ? Colors.white
                                      : ink,
                                ),
                                backgroundColor:
                                    _start ==
                                            _day(
                                              from.isBefore(_first)
                                                  ? _first
                                                  : from,
                                            ) &&
                                        _end == _day(to)
                                    ? AppColors.blue
                                    : (dark
                                          ? Colors.white10
                                          : AppColors.background),
                                side: BorderSide(
                                  color: dark
                                      ? Colors.white12
                                      : AppColors.divider,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    // ---- Month switcher.
                    Row(
                      children: [
                        _NavButton(
                          Icons.chevron_left_rounded,
                          _canPrev ? () => _go(-1) : null,
                        ),
                        Expanded(
                          child: Column(
                            children: [
                              Text(
                                Fmt.month(_month),
                                style: TextStyle(
                                  color: ink,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              Text(
                                tamilMonths,
                                style: festivalText(
                                  AppColors.blue,
                                  12.5,
                                  weight: FontWeight.w700,
                                  height: 1.35,
                                ),
                              ),
                            ],
                          ),
                        ),
                        _NavButton(
                          Icons.chevron_right_rounded,
                          _canNext ? () => _go(1) : null,
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        for (var i = 0; i < 7; i++)
                          Expanded(
                            child: Center(
                              child: Text(
                                weekdays[i],
                                style: festivalText(
                                  i == 0
                                      ? AppColors.expense
                                      : context.secondaryText,
                                  11.5,
                                  weight: FontWeight.w700,
                                  height: 1.3,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    // ---- Days. Swipe sideways to change month.
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                      decoration: BoxDecoration(
                        color: dark ? Colors.white.withValues(alpha: 0.04) : const Color(0xFFF6F8FD),
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(color: dark ? Colors.white10 : const Color(0xFFE6EBF5)),
                      ),
                      child: GestureDetector(
                      onHorizontalDragEnd: (d) {
                        final v = d.primaryVelocity ?? 0;
                        if (v.abs() > 200) _go(v < 0 ? 1 : -1);
                      },
                      child: Column(
                        children: [
                          for (var r = 0; r < rows; r++)
                            Row(
                              children: [
                                for (var c = 0; c < 7; c++)
                                  Expanded(
                                    child: () {
                                      final n = r * 7 + c - firstWeekday + 1;
                                      if (n < 1 || n > daysInMonth) {
                                        return const SizedBox(height: 52);
                                      }
                                      final d = DateTime(
                                        _month.year,
                                        _month.month,
                                        n,
                                      );
                                      final enabled =
                                          !d.isBefore(_first) &&
                                          !d.isAfter(_last);
                                      final isStart =
                                              start != null && d == start,
                                          isEnd = end != null && d == end;
                                      final inRange =
                                          start != null &&
                                          end != null &&
                                          !d.isBefore(start) &&
                                          !d.isAfter(end);
                                      return _DayCell(
                                        day: n,
                                        tamilDay: TamilCalendar.of(d).day,
                                        festival: marks[n],
                                        enabled: enabled,
                                        isToday: d == today,
                                        isSunday: c == 0,
                                        isStart: isStart,
                                        isEnd: isEnd,
                                        inRange: inRange,
                                        single: start != null && start == end,
                                        moon: () {
                                          final p = Panchangam.of(d);
                                          return p.isFullMoon ? 1 : (p.isNewMoon ? -1 : 0);
                                        }(),
                                        focused: focusHere && d == _focus,
                                        future: d.isAfter(_last),
                                        onTap: enabled ? () => _tap(d) : () => _look(d),
                                      );
                                    }(),
                                  ),
                              ],
                            ),
                        ],
                      ),
                    ),
                    ),
                    // ---- Picture of the festival on the tapped day.
                    AnimatedSize(
                      duration: const Duration(milliseconds: 220),
                      alignment: Alignment.topCenter,
                      child: _preview == null
                          ? const SizedBox(width: double.infinity)
                          : Padding(
                              key: _previewKey,
                              padding: const EdgeInsets.only(top: 10),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  FestivalHeaderCard(
                                    key: ValueKey(_preview!.key),
                                    festival: _preview!,
                                    language: lang,
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    '${_preview!.start == _preview!.end ? Fmt.date(_preview!.start) : '${Fmt.shortDate(_preview!.start)} – ${Fmt.date(_preview!.end)}'}'
                                    '${_preview!.provisional ? (tamil ? '  ·  தேதி உறுதிப்படுத்தப்படவில்லை' : '  ·  date to be confirmed') : ''}'
                                    '  ·  ${tamil ? 'முழுத்திரையில் பார்க்க தட்டவும்' : 'tap the picture for full view'}',
                                    style: festivalText(
                                      context.secondaryText,
                                      11,
                                      weight: FontWeight.w600,
                                      height: 1.35,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                    ),
                    // ---- Panchangam of the tapped day.
                    const SizedBox(height: 12),
                    if (focusHere) ...[
                      _PanchangamCard(date: _focus, tamil: tamil),
                      const SizedBox(height: 12),
                      _RasiPalanCard(date: _focus, tamil: tamil),
                    ] else
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        decoration: BoxDecoration(
                          color: _saffron.withValues(alpha: dark ? 0.14 : 0.08),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: _saffron.withValues(alpha: 0.3)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.touch_app_rounded, size: 18, color: _saffron),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                tamil ? 'பஞ்சாங்கம் பார்க்க ஒரு நாளைத் தட்டவும்' : 'Tap a day to see its panchangam',
                                style: festivalText(ink, 12.5, weight: FontWeight.w600, height: 1.4),
                              ),
                            ),
                          ],
                        ),
                      ),
                    // ---- Festivals this month.
                    if (listed.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          tamil ? 'இம்மாத விழாக்கள்' : 'Festivals this month',
                          style: festivalText(
                            context.secondaryText,
                            11.5,
                            weight: FontWeight.w700,
                            height: 1.3,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          for (final (d, f) in listed.values)
                            GestureDetector(
                              onTap: () => setState(() {
                                if (_preview?.key != f.key) _focus = DateTime(_month.year, _month.month, d);
                                _show(_preview?.key == f.key ? null : f);
                              }),
                              child: Container(
                                padding: const EdgeInsets.fromLTRB(6, 4, 10, 4),
                                decoration: BoxDecoration(
                                  color: _mark(
                                    f,
                                  ).withValues(alpha: dark ? 0.22 : 0.1),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: _preview?.key == f.key
                                        ? _mark(f)
                                        : Colors.transparent,
                                    width: 1.4,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      width: 22,
                                      height: 22,
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        color: _mark(f),
                                        shape: BoxShape.circle,
                                      ),
                                      child: Text(
                                        '$d',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      f.name(
                                        tamil
                                            ? FestivalLanguage.tamil
                                            : FestivalLanguage.english,
                                      ),
                                      style: festivalText(
                                        ink,
                                        12,
                                        weight: FontWeight.w600,
                                        height: 1.35,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 8),
                    Text(
                      tamil
                          ? 'சிறிய எண்கள் தமிழ் நாட்கள். பஞ்சாங்கம் சென்னைக்குக் கணிக்கப்பட்டது; அச்சுப் பஞ்சாங்கத்துடன் சிறிது வேறுபடலாம்.'
                          : 'Small numbers are Tamil days. Panchangam is calculated for Chennai and may differ slightly from a printed almanac.',
                      textAlign: TextAlign.center,
                      style: festivalText(
                        context.secondaryText,
                        10.5,
                        weight: FontWeight.w500,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      tamil
                          ? 'எதிர்கால நாட்களைப் பார்க்கலாம்; வடிகட்ட இன்று வரை மட்டுமே தேர்ந்தெடுக்க முடியும்.'
                          : 'Future dates can be viewed, but the filter can only use dates up to today.',
                      textAlign: TextAlign.center,
                      style: festivalText(
                        context.secondaryText,
                        10.5,
                        weight: FontWeight.w500,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            // ---- Actions.
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: FilledButton(
                      // Off while a future day is being looked at: it cannot
                      // be part of the filter.
                      onPressed: start == null || (focusHere && _focus.isAfter(_last))
                          ? null
                          : () => Navigator.pop(
                              context,
                              DateTimeRange(start: start, end: end!),
                            ),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: Text(
                        start == null
                            ? 'Apply'
                            : 'Apply  ·  ${end!.difference(start).inDays + 1} ${end.difference(start).inDays == 0 ? 'day' : 'days'}',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Marker colour for a festival: its accent, or its background when the
  /// accent is too pale to see on white.
  static Color _mark(FestivalOccurrence f) =>
      f.palette.accent.computeLuminance() > 0.6
      ? f.palette.bottom
      : f.palette.accent;
}

class _NavButton extends StatelessWidget {
  const _NavButton(this.icon, this.onTap);
  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: context.isDark ? Colors.white10 : AppColors.background,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    child: InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: SizedBox(
        width: 40,
        height: 40,
        child: Icon(
          icon,
          color: onTap == null
              ? context.secondaryText.withValues(alpha: 0.35)
              : (context.isDark ? Colors.white : AppColors.navy),
        ),
      ),
    ),
  );
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.day,
    required this.tamilDay,
    required this.festival,
    required this.enabled,
    required this.isToday,
    required this.isSunday,
    required this.isStart,
    required this.isEnd,
    required this.inRange,
    required this.single,
    required this.moon,
    required this.focused,
    required this.future,
    required this.onTap,
  });

  final int day;
  final int tamilDay;
  final FestivalOccurrence? festival;
  final bool enabled;
  final bool isToday;
  final bool isSunday;
  final bool isStart;
  final bool isEnd;
  final bool inRange;
  final bool single;

  /// 1 = full moon, -1 = new moon, 0 = neither.
  final int moon;

  /// The day whose panchangam is showing.
  final bool focused;

  /// After today: shown like any other day, but cannot be chosen.
  final bool future;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final dark = context.isDark;
    final edge = isStart || isEnd;
    final shown = enabled || future;
    final band = AppColors.blue.withValues(alpha: dark ? 0.28 : 0.13);
    final ink = edge
        ? Colors.white
        : !shown
        ? context.secondaryText.withValues(alpha: 0.45)
        : isSunday
        ? AppColors.expense
        : (dark ? Colors.white : AppColors.textPrimary);
    final f = festival;
    final cut = dark ? AppColors.darkCard : Colors.white;
    return Semantics(
      button: true,
      selected: inRange,
      // One clean label per day ("15, Pongal"), not the two numbers inside.
      excludeSemantics: true,
      onTap: onTap,
      label: '$day${f == null ? '' : ', ${f.text.nameEn}'}',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          height: 54,
          child: Stack(
            alignment: Alignment.center,
            children: [
              // Range band: full width in the middle, half at the ends.
              if (inRange && !single)
                Positioned.fill(
                  top: 6,
                  bottom: 6,
                  child: FractionallySizedBox(
                    widthFactor: edge ? 0.5 : 1,
                    alignment: isStart ? Alignment.centerRight : Alignment.centerLeft,
                    child: ColoredBox(color: band),
                  ),
                ),
              AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                width: 44,
                height: 46,
                decoration: BoxDecoration(
                  color: edge
                      ? null
                      : focused
                      ? AppColors.blue.withValues(alpha: dark ? 0.22 : 0.1)
                      : null,
                  gradient: edge
                      ? const LinearGradient(
                          colors: [AppColors.navy, AppColors.blue],
                          begin: Alignment.bottomLeft,
                          end: Alignment.topRight,
                        )
                      : null,
                  borderRadius: BorderRadius.circular(15),
                  border: edge
                      ? null
                      : isToday
                      ? Border.all(color: AppColors.blue, width: 1.6)
                      : focused
                      ? Border.all(color: AppColors.blue.withValues(alpha: 0.55), width: 1.2)
                      : null,
                  boxShadow: edge
                      ? [
                          BoxShadow(
                            color: AppColors.blue.withValues(alpha: 0.35),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ]
                      : null,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      '$day',
                      style: TextStyle(
                        color: ink,
                        fontSize: 15,
                        fontWeight: edge || isToday ? FontWeight.w800 : FontWeight.w600,
                        height: 1.15,
                      ),
                    ),
                    Text(
                      '$tamilDay',
                      style: TextStyle(
                        color: edge
                            ? Colors.white70
                            : (shown ? AppColors.blue.withValues(alpha: dark ? 0.9 : 0.75) : ink),
                        fontSize: 9.5,
                        fontWeight: FontWeight.w600,
                        height: 1.2,
                      ),
                    ),
                  ],
                ),
              ),
              if (f != null)
                Positioned(
                  top: 5,
                  right: 6,
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: _TamilRangePickerState._mark(f),
                      shape: BoxShape.circle,
                      border: Border.all(color: edge ? Colors.white : cut, width: 1),
                    ),
                  ),
                ),
              // Full moon (gold) / new moon (dark).
              if (moon != 0)
                Positioned(
                  top: 5,
                  left: 6,
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: moon > 0 ? const Color(0xFFFFC53D) : const Color(0xFF2B3345),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: moon > 0 ? const Color(0xFFE8890C) : (dark ? Colors.white54 : const Color(0xFF8B95A9)),
                        width: 1,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

const _saffron = Color(0xFFE8890C), _saffronDeep = Color(0xFFC2410C);
const _good = Color(0xFF067647);

/// The day's almanac: Tamil date, tithi, star, yoga, karana, sun times and
/// the three daily periods.
class _PanchangamCard extends StatelessWidget {
  const _PanchangamCard({required this.date, required this.tamil});
  final DateTime date;
  final bool tamil;

  @override
  Widget build(BuildContext context) {
    final dark = context.isDark;
    final p = Panchangam.of(date), t = TamilCalendar.of(date);
    final ink = dark ? Colors.white : const Color(0xFF3B2409);
    final soft = dark ? Colors.white70 : const Color(0xFF8A6A3F);
    final observance = p.observance(tamil);

    String till(DateTime end) {
      final next = end.day != date.day;
      final at = Panchangam.clock(end.hour * 60 + end.minute);
      return tamil ? '${next ? 'மறுநாள் ' : ''}$at வரை' : 'till ${next ? 'next day ' : ''}$at';
    }

    Widget fact(String label, String value, [String? note]) => Expanded(
      child: Container(
        padding: const EdgeInsets.fromLTRB(10, 8, 8, 8),
        decoration: BoxDecoration(
          color: dark ? Colors.white.withValues(alpha: 0.06) : Colors.white.withValues(alpha: 0.75),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: festivalText(soft, 10.5, weight: FontWeight.w700, height: 1.3)),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: festivalText(ink, 13, weight: FontWeight.w700, height: 1.4),
            ),
            if (note != null)
              Text(
                note,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: festivalText(soft, 10.5, weight: FontWeight.w500, height: 1.3),
              ),
          ],
        ),
      ),
    );

    Widget period(String label, DaySpan v, Color c) => Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 7),
        decoration: BoxDecoration(
          color: c.withValues(alpha: dark ? 0.22 : 0.1),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: c.withValues(alpha: 0.35)),
        ),
        child: Column(
          children: [
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: festivalText(dark ? Colors.white : c, 10.5, weight: FontWeight.w800, height: 1.3),
            ),
            const SizedBox(height: 1),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                '${Panchangam.clock(v.start).replaceAll(' ', '\u00A0')} – ${Panchangam.clock(v.end).replaceAll(' ', '\u00A0')}',
                style: TextStyle(color: ink, fontSize: 11, fontWeight: FontWeight.w700, height: 1.3),
              ),
            ),
          ],
        ),
      ),
    );

    String range(int from, int to) =>
        '${Panchangam.clock(from).replaceAll(' ', '\u00A0')} – ${Panchangam.clock(to).replaceAll(' ', '\u00A0')}';

    // "6:37 – 8:02 AM": the first AM/PM is dropped when both ends share it.
    String shortRange(int from, int to) {
      final a = Panchangam.clock(from), b = Panchangam.clock(to);
      final same = a.substring(a.length - 2) == b.substring(b.length - 2);
      return '${same ? a.substring(0, a.length - 3) : a.replaceAll(' ', '\u00A0')} – ${b.replaceAll(' ', '\u00A0')}';
    }

    Widget slot(String label, DaySpan v) => Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          color: dark ? Colors.white.withValues(alpha: 0.07) : Colors.white.withValues(alpha: 0.85),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: festivalText(soft, 10.5, weight: FontWeight.w700, height: 1.3)),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                range(v.start, v.end),
                style: TextStyle(color: ink, fontSize: 12.5, fontWeight: FontWeight.w800, height: 1.35),
              ),
            ),
          ],
        ),
      ),
    );

    // The good Gowri periods of the day or night, as small chips.
    Widget gowri(String label, List<GowriSpan> all) => Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 34,
          child: Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(label, style: festivalText(soft, 10.5, weight: FontWeight.w700, height: 1.3)),
          ),
        ),
        Expanded(
          child: Wrap(
            spacing: 6,
            runSpacing: 5,
            children: [
              for (final g in all.where((g) => g.good))
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                  decoration: BoxDecoration(
                    color: dark ? Colors.white.withValues(alpha: 0.07) : Colors.white.withValues(alpha: 0.85),
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: '${g.name(tamil)}  ',
                          style: tamil
                              ? festivalText(dark ? const Color(0xFF75E0A7) : _good, 10.5, weight: FontWeight.w800, height: 1.35)
                              : TextStyle(color: dark ? const Color(0xFF75E0A7) : _good, fontSize: 10.5, fontWeight: FontWeight.w800, height: 1.35),
                        ),
                        TextSpan(
                          text: shortRange(g.start, g.end),
                          style: TextStyle(color: ink, fontSize: 10.5, fontWeight: FontWeight.w600, height: 1.35),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );

    Widget sun(IconData icon, String label, int minutes) => Expanded(
      child: Row(
        children: [
          Icon(icon, size: 16, color: _saffron),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              '$label  ${Panchangam.clock(minutes)}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: festivalText(ink, 11.5, weight: FontWeight.w600, height: 1.3),
            ),
          ),
        ],
      ),
    );

    return Container(
      key: const ValueKey('panchangam'),
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: dark
              ? [const Color(0xFF3A2A14), const Color(0xFF1F2636)]
              : [const Color(0xFFFFF3DC), const Color(0xFFFFE9D2)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _saffron.withValues(alpha: dark ? 0.35 : 0.3)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              // Date tile.
              Container(
                width: 54,
                height: 58,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [_saffron, _saffronDeep],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(color: _saffronDeep.withValues(alpha: 0.3), blurRadius: 10, offset: const Offset(0, 4)),
                  ],
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      '${t.day}',
                      style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800, height: 1.1),
                    ),
                    Text(
                      tamil ? t.monthTa : t.monthEn,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: festivalText(Colors.white, 9.5, weight: FontWeight.w700, height: 1.3),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tamil ? 'பஞ்சாங்கம்' : 'Panchangam',
                      style: festivalText(_saffron, 11, weight: FontWeight.w800, height: 1.3),
                    ),
                    Text(
                      '${Fmt.date(date)}  ·  ${p.weekdayName(tamil)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: festivalText(ink, 14, weight: FontWeight.w800, height: 1.4),
                    ),
                    if (observance != null)
                      Container(
                        margin: const EdgeInsets.only(top: 3),
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(color: _saffron, borderRadius: BorderRadius.circular(8)),
                        child: Text(
                          observance,
                          style: festivalText(Colors.white, 10.5, weight: FontWeight.w700, height: 1.35),
                        ),
                      ),
                  ],
                ),
              ),
              // Moon phase of the day.
              Column(
                children: [
                  CustomPaint(size: const Size(34, 34), painter: _MoonPainter((p.tithi + 0.5) / 30)),
                  const SizedBox(height: 2),
                  Text(p.pakshaName(tamil), style: festivalText(soft, 9.5, weight: FontWeight.w700, height: 1.3)),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              fact(tamil ? 'திதி' : 'Tithi', p.tithiName(tamil), till(p.tithiEnds)),
              const SizedBox(width: 8),
              fact(tamil ? 'நட்சத்திரம்' : 'Star', p.nakshatraName(tamil), till(p.nakshatraEnds)),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              fact(tamil ? 'யோகம்' : 'Yogam', p.yogaName(tamil)),
              const SizedBox(width: 8),
              fact(tamil ? 'கரணம்' : 'Karanam', p.karanaName(tamil)),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              sun(Icons.wb_sunny_rounded, tamil ? 'உதயம்' : 'Sunrise', p.sunrise),
              const SizedBox(width: 8),
              sun(Icons.wb_twilight_rounded, tamil ? 'அஸ்தமனம்' : 'Sunset', p.sunset),
            ],
          ),
          const SizedBox(height: 10),
          // ---- Good times.
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(10, 9, 10, 10),
            decoration: BoxDecoration(
              color: _good.withValues(alpha: dark ? 0.2 : 0.08),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: _good.withValues(alpha: 0.35)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.verified_rounded, size: 15, color: _good),
                    const SizedBox(width: 5),
                    Text(
                      tamil ? 'நல்ல நேரம்' : 'Nalla neram',
                      style: festivalText(dark ? Colors.white : _good, 12, weight: FontWeight.w800, height: 1.3),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    slot(tamil ? 'காலை' : 'Morning', p.nallaNeramMorning),
                    const SizedBox(width: 8),
                    slot(tamil ? 'மாலை' : 'Evening', p.nallaNeramEvening),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  tamil ? 'கௌரி நல்ல நேரம்' : 'Gowri nalla neram',
                  style: festivalText(dark ? Colors.white : _good, 12, weight: FontWeight.w800, height: 1.3),
                ),
                const SizedBox(height: 5),
                gowri(tamil ? 'பகல்' : 'Day', p.gowriDay),
                const SizedBox(height: 6),
                gowri(tamil ? 'இரவு' : 'Night', p.gowriNight),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              period(tamil ? 'ராகு காலம்' : 'Rahu kalam', p.rahuKalam, const Color(0xFFD92D20)),
              const SizedBox(width: 6),
              period(tamil ? 'எமகண்டம்' : 'Yamagandam', p.yamagandam, const Color(0xFFB54708)),
              const SizedBox(width: 6),
              period(tamil ? 'குளிகை' : 'Kuligai', p.kuligai, const Color(0xFF067647)),
            ],
          ),
        ],
      ),
    );
  }
}

/// The moon as it looks at [phase]: 0 = new, 0.5 = full, 1 = new again.
class _MoonPainter extends CustomPainter {
  const _MoonPainter(this.phase);
  final double phase;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero), r = size.shortestSide / 2 - 1;
    final rect = Rect.fromCircle(center: c, radius: r);
    final darkSide = Paint()..color = const Color(0xFF2B3345);
    final lit = Paint()..color = const Color(0xFFFFE08A);
    canvas.drawCircle(c, r, darkSide);
    final waxing = phase < 0.5;
    // Lit half: right while waxing, left while waning.
    canvas.drawArc(rect, waxing ? -1.5708 : 1.5708, 3.14159, true, lit);
    // The terminator: an ellipse that hides part of the lit half before the
    // half moon and adds to it after.
    final k = (1 - 2 * (waxing ? phase : 1 - phase) * 2).clamp(-1.0, 1.0); // 1 new … -1 full
    canvas.drawOval(Rect.fromCenter(center: c, width: 2 * r * k.abs(), height: 2 * r), k > 0 ? darkSide : lit);
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..color = const Color(0xFFE8890C).withValues(alpha: 0.6),
    );
  }

  @override
  bool shouldRepaint(_MoonPainter old) => old.phase != phase;
}

const _indigo = Color(0xFF4F46E5);

/// Rasi palan: how the day goes for each moon sign, read off the moon's
/// position (chandra balam). The user's own sign is remembered.
class _RasiPalanCard extends StatefulWidget {
  const _RasiPalanCard({required this.date, required this.tamil});
  final DateTime date;
  final bool tamil;

  @override
  State<_RasiPalanCard> createState() => _RasiPalanCardState();
}

class _RasiPalanCardState extends State<_RasiPalanCard> {
  static const _prefKey = 'calendar_my_rasi';

  /// Kept for the session so the card does not blink while prefs load.
  static int? _mine;
  int? _rasi = _mine;

  @override
  void initState() {
    super.initState();
    if (_mine == null) _load();
  }

  Future<void> _load() async {
    try {
      final v = (await SharedPreferences.getInstance()).getInt(_prefKey);
      if (v != null && v >= 0 && v < 12 && mounted) setState(() => _rasi = _mine = v);
    } catch (_) {
      // No saved sign: the card simply asks for one.
    }
  }

  Future<void> _pick(int r) async {
    setState(() => _rasi = _mine = r);
    try {
      await (await SharedPreferences.getInstance()).setInt(_prefKey, r);
    } catch (_) {}
  }

  static const _levelColors = [Color(0xFF067647), Color(0xFFB54708), Color(0xFFD92D20)];

  @override
  Widget build(BuildContext context) {
    final dark = context.isDark, tamil = widget.tamil;
    final p = Panchangam.of(widget.date);
    final ink = dark ? Colors.white : const Color(0xFF1E1B4B);
    final soft = dark ? Colors.white70 : const Color(0xFF6366A0);
    final names = tamil ? Panchangam.rasisTa : Panchangam.rasisEn;
    final levels = tamil ? const ['நல்ல நாள்', 'சாதாரணம்', 'கவனம் தேவை'] : const ['Good day', 'Average', 'Be careful'];
    final r = _rasi;

    Widget info(String label, String value) => Expanded(
      child: Container(
        padding: const EdgeInsets.fromLTRB(10, 7, 8, 7),
        decoration: BoxDecoration(
          color: dark ? Colors.white.withValues(alpha: 0.06) : Colors.white.withValues(alpha: 0.8),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: festivalText(soft, 10.5, weight: FontWeight.w700, height: 1.3)),
            Text(value, maxLines: 1, overflow: TextOverflow.ellipsis, style: festivalText(ink, 13, weight: FontWeight.w700, height: 1.4)),
          ],
        ),
      ),
    );

    return Container(
      key: const ValueKey('rasi-palan'),
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: dark ? [const Color(0xFF26235A), const Color(0xFF1F2636)] : [const Color(0xFFEEF0FF), const Color(0xFFF6EEFF)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _indigo.withValues(alpha: dark ? 0.45 : 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [_indigo, Color(0xFF9333EA)]),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: const Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 18),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tamil ? 'ராசி பலன்' : 'Rasi palan (horoscope)',
                      style: festivalText(ink, 14, weight: FontWeight.w800, height: 1.35),
                    ),
                    Text(
                      Fmt.date(widget.date),
                      style: TextStyle(color: soft, fontSize: 11, fontWeight: FontWeight.w600, height: 1.3),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              info(tamil ? 'சந்திரன் இருக்கும் ராசி' : 'Moon is in', names[p.moonRasi]),
              const SizedBox(width: 8),
              info(tamil ? 'சந்திராஷ்டமம்' : 'Chandrashtamam', names[p.chandrashtamaRasi]),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            tamil ? 'உங்கள் ராசியைத் தேர்ந்தெடுக்கவும்' : 'Choose your rasi',
            style: festivalText(soft, 10.5, weight: FontWeight.w700, height: 1.3),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (var i = 0; i < 12; i++)
                GestureDetector(
                  onTap: () => _pick(i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    padding: const EdgeInsets.fromLTRB(7, 4, 9, 4),
                    decoration: BoxDecoration(
                      color: r == i ? _indigo : (dark ? Colors.white.withValues(alpha: 0.07) : Colors.white.withValues(alpha: 0.85)),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: r == i ? _indigo : _indigo.withValues(alpha: 0.18)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // How the day looks for this sign.
                        Container(
                          width: 7,
                          height: 7,
                          decoration: BoxDecoration(
                            color: _levelColors[p.rasiLevel(i)],
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 0.8),
                          ),
                        ),
                        const SizedBox(width: 5),
                        Text(
                          names[i],
                          style: festivalText(r == i ? Colors.white : ink, 11.5, weight: FontWeight.w700, height: 1.35),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          if (r != null) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
              decoration: BoxDecoration(
                color: _levelColors[p.rasiLevel(r)].withValues(alpha: dark ? 0.22 : 0.09),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: _levelColors[p.rasiLevel(r)].withValues(alpha: 0.4)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          tamil ? names[r] : '${names[r]} (${Panchangam.rasisWestern[r]})',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: festivalText(ink, 13.5, weight: FontWeight.w800, height: 1.35),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(color: _levelColors[p.rasiLevel(r)], borderRadius: BorderRadius.circular(8)),
                        child: Text(
                          levels[p.rasiLevel(r)],
                          style: festivalText(Colors.white, 10.5, weight: FontWeight.w700, height: 1.35),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    p.rasiPalan(r, tamil),
                    style: festivalText(ink, 12.5, weight: FontWeight.w500, height: 1.45),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 8),
          Text(
            tamil
                ? 'சந்திரனின் நிலையை வைத்துக் கணிக்கப்படும் பொதுவான பலன் (சந்திர பலம்); தனிப்பட்ட ஜாதகப் பலன் அல்ல.'
                : 'A general guide from the moon\'s position (chandra balam), not a personal horoscope reading.',
            style: festivalText(soft, 10, weight: FontWeight.w500, height: 1.4),
          ),
        ],
      ),
    );
  }
}
