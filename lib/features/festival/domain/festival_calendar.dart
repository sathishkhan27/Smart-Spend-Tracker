import 'dart:ui' show Color;

import 'festival.dart';
import 'festival_catalog.dart';

/// Remote / cached festival configuration (Firestore `app_config/festivals`).
/// Everything is optional: with none of it, the built-in calendar applies.
///
/// ```json
/// {
///   "enabled": true,
///   "notificationHour": 8,
///   "islamicOffsetDays": 0,
///   "festivals": {
///     "eid_al_fitr": {
///       "enabled": true, "priority": 120, "days": 2, "notify": true,
///       "dates": { "2027": { "start": "2027-03-10", "end": "2027-03-11" } },
///       "greetingTa": "…", "greetingEn": "…", "wishTa": "…", "wishEn": "…",
///       "colors": ["#0B3D2E", "#14624A", "#F5C542"],
///       "splashImageUrl": "https://…", "headerImageUrl": "https://…",
///       "yearly": { "2028": { "greetingEn": "…", "splashImageUrl": "https://…" } }
///     }
///   },
///   "custom": [
///     { "id": "founders_day", "scene": "new_year", "category": "international",
///       "nameTa": "…", "nameEn": "…", "greetingTa": "…", "greetingEn": "…",
///       "wishTa": "…", "wishEn": "…", "priority": 60,
///       "dates": { "2027": { "start": "2027-06-01" } } }
///   ]
/// }
/// ```
class FestivalConfig {
  const FestivalConfig({
    this.enabled = true,
    this.notificationHour = 8,
    this.islamicOffsetDays = 0,
    this.launcherIcons = true,
    this.festivals = const {},
    this.custom = const [],
  });

  final bool enabled;
  final int notificationHour;

  /// Shifts every Islamic date (regional moon sighting), e.g. 1.
  final int islamicOffsetDays;

  /// Remote switch for changing the home-screen icon on major festivals
  /// (`"launcherIcons": false` turns it off for everyone).
  final bool launcherIcons;
  final Map<String, Map<String, dynamic>> festivals;
  final List<Map<String, dynamic>> custom;

  static const empty = FestivalConfig();

  /// Tolerant parse: anything malformed is ignored, never thrown.
  factory FestivalConfig.fromJson(Map<String, dynamic>? j) {
    if (j == null) return empty;
    try {
      final f = <String, Map<String, dynamic>>{};
      final raw = j['festivals'];
      if (raw is Map) {
        raw.forEach((k, v) {
          if (k is String && v is Map) f[k] = Map<String, dynamic>.from(v);
        });
      }
      final hour = j['notificationHour'];
      final off = j['islamicOffsetDays'];
      return FestivalConfig(
        enabled: j['enabled'] != false,
        notificationHour: hour is num && hour >= 0 && hour <= 23 ? hour.toInt() : 8,
        islamicOffsetDays: off is num && off.abs() <= 3 ? off.toInt() : 0,
        launcherIcons: j['launcherIcons'] != false,
        festivals: f,
        custom: [
          if (j['custom'] is List)
            for (final c in j['custom'] as List)
              if (c is Map && c['id'] is String) Map<String, dynamic>.from(c),
        ],
      );
    } catch (_) {
      return empty;
    }
  }
}

/// Finds which festivals fall on which days. Pure Dart; dates are calendar
/// days in India (the caller passes "today" in Asia/Kolkata).
class FestivalCalendar {
  FestivalCalendar([this.config = FestivalConfig.empty, List<FestivalDef>? catalog]) : _catalog = catalog ?? FestivalCatalog.all;

  final FestivalConfig config;
  final List<FestivalDef> _catalog;
  final _cache = <int, List<FestivalOccurrence>>{};

  /// Built-in festivals plus remote "custom" ones (which reuse a built-in
  /// artwork through `scene`).
  late final List<FestivalDef> defs = [
    ..._catalog,
    for (final c in config.custom)
      if (!_catalog.any((d) => d.id == c['id'])) _customDef(c),
  ];

  static FestivalDef _customDef(Map<String, dynamic> c) {
    final base = FestivalCatalog.byId(c['scene'] as String? ?? '') ?? FestivalCatalog.byId('new_year')!;
    return FestivalDef(
      id: c['id'] as String,
      category: FestivalCategory.values.firstWhere((v) => v.name == c['category'], orElse: () => FestivalCategory.international),
      rule: const ListedDate({}),
      text: FestivalText(
        nameTa: c['nameEn'] as String? ?? c['id'] as String,
        nameEn: c['nameEn'] as String? ?? c['id'] as String,
        greetTa: c['greetingEn'] as String? ?? '',
        greetEn: c['greetingEn'] as String? ?? '',
        wishTa: c['wishEn'] as String? ?? '',
        wishEn: c['wishEn'] as String? ?? '',
      ).merge(c),
      palette: base.palette,
      priority: (c['priority'] as num?)?.toInt() ?? 50,
      days: (c['days'] as num?)?.toInt() ?? 1,
      region: c['region'] as String? ?? 'India',
      scene: base.sceneId,
    );
  }

  /// Every festival in [year], earliest first.
  List<FestivalOccurrence> occurrences(int year) => _cache.putIfAbsent(year, () {
        final out = <FestivalOccurrence>[];
        for (final d in defs) {
          final o = config.festivals[d.id] ?? (config.custom.where((c) => c['id'] == d.id).firstOrNull);
          if (o?['enabled'] == false) continue;
          for (final (start, provisional, end) in _dates(d, year, o)) {
            final yearly = (o?['yearly'] is Map ? (o!['yearly'] as Map)['$year'] : null);
            final y = yearly is Map ? Map<String, dynamic>.from(yearly) : null;
            final days = (o?['days'] as num?)?.toInt() ?? d.days;
            out.add(FestivalOccurrence(
              def: d,
              year: year,
              start: start,
              end: end ?? plusDays(start, (days < 1 ? 1 : days) - 1),
              text: d.text.merge(o).merge(y),
              palette: _palette(y?['colors'] ?? o?['colors'], d.palette),
              priority: (o?['priority'] as num?)?.toInt() ?? d.priority,
              provisional: provisional,
              notify: o?['notify'] != false,
              splashImageUrl: _url(y?['splashImageUrl'] ?? o?['splashImageUrl']),
              headerImageUrl: _url(y?['headerImageUrl'] ?? o?['headerImageUrl']),
            ));
          }
        }
        out.sort((a, b) => a.start.compareTo(b.start));
        return out;
      });

  /// Festivals active on [day], most important first: higher priority, then
  /// the shorter one (a single-day festival beats a long season it falls in).
  List<FestivalOccurrence> activeOn(DateTime day) {
    if (!config.enabled) return const [];
    final d = DateTime(day.year, day.month, day.day);
    final list = [
      // A festival can start in one year and run into the next.
      for (final y in [d.year - 1, d.year])
        for (final o in occurrences(y))
          if (o.activeOn(d)) o,
    ]..sort((a, b) {
        final p = b.priority.compareTo(a.priority);
        if (p != 0) return p;
        final len = a.days.compareTo(b.days);
        return len != 0 ? len : a.id.compareTo(b.id);
      });
    return list;
  }

  FestivalOccurrence? primaryOn(DateTime day) => activeOn(day).firstOrNull;

  /// Next festivals starting on or after [day] (for scheduling wishes).
  List<FestivalOccurrence> upcoming(DateTime day, {int limit = 5}) {
    final d = DateTime(day.year, day.month, day.day);
    return [
      for (final y in [d.year, d.year + 1])
        for (final o in occurrences(y))
          if (!o.start.isBefore(d)) o,
    ].take(limit).toList();
  }

  // ---------------------------------------------------------------- dates

  /// (start, provisional, explicit end) for [d] in [year]: a remote date
  /// wins; otherwise the rule.
  List<(DateTime, bool, DateTime?)> _dates(FestivalDef d, int year, Map<String, dynamic>? o) {
    final remote = o?['dates'] is Map ? (o!['dates'] as Map)['$year'] : null;
    if (remote is Map) {
      final s = _parseDate(remote['start']);
      if (s != null) return [(s, false, _parseDate(remote['end']))];
    } else if (remote is String) {
      final s = _parseDate(remote);
      if (s != null) return [(s, false, null)];
    }
    final rule = d.rule;
    switch (rule) {
      case FixedDate():
        final e = rule.exceptions[year];
        return [(DateTime(year, e?.$1 ?? rule.month, e?.$2 ?? rule.day), false, null)];
      case EasterOffset():
        return [(plusDays(easterSunday(year), rule.days), false, null)];
      case HijriDate():
        final off = config.islamicOffsetDays + ((o?['offsetDays'] as num?)?.toInt() ?? 0);
        return [
          for (final g in hijriInGregorianYear(rule.month, rule.day, year, offsetDays: off)) (g, true, null),
        ];
      case ListedDate():
        final e = rule.dates[year];
        return e == null ? const [] : [(DateTime(year, e.$1, e.$2), true, null)];
      case AfterFestival():
        final base = defs.where((x) => x.id == rule.festivalId).firstOrNull;
        if (base == null) return const [];
        return [
          for (final (s, p, _) in _dates(base, year, config.festivals[base.id])) (plusDays(s, rule.days), p, null),
        ];
    }
  }

  static DateTime? _parseDate(Object? v) {
    if (v is! String) return null;
    final m = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(v.trim());
    if (m == null) return null;
    final y = int.parse(m.group(1)!), mo = int.parse(m.group(2)!), d = int.parse(m.group(3)!);
    if (mo < 1 || mo > 12 || d < 1 || d > 31) return null;
    return DateTime(y, mo, d);
  }

  static String? _url(Object? v) => v is String && v.startsWith('https://') ? v : null;

  static FestivalPalette _palette(Object? v, FestivalPalette fallback) {
    if (v is! List || v.length < 3) return fallback;
    final c = [for (final x in v.take(3)) _color(x)];
    if (c.any((x) => x == null)) return fallback;
    final lum = c[0]!.computeLuminance();
    return FestivalPalette(c[0]!, c[1]!, c[2]!, lightBackground: lum > 0.6);
  }

  static Color? _color(Object? v) {
    if (v is! String) return null;
    final h = v.replaceAll('#', '');
    final n = int.tryParse(h.length == 6 ? 'FF$h' : h, radix: 16);
    return n == null || (h.length != 6 && h.length != 8) ? null : Color(n);
  }
}

/// Calendar-day arithmetic (never shifted by daylight-saving changes).
DateTime plusDays(DateTime d, int n) => DateTime(d.year, d.month, d.day + n);

/// Easter Sunday (Gregorian computus, Meeus/Jones/Butcher).
DateTime easterSunday(int year) {
  final a = year % 19, b = year ~/ 100, c = year % 100;
  final d = b ~/ 4, e = b % 4, f = (b + 8) ~/ 25, g = (b - f + 1) ~/ 3;
  final h = (19 * a + b - d - g + 15) % 30;
  final i = c ~/ 4, k = c % 4;
  final l = (32 + 2 * e + 2 * i - h - k) % 7;
  final m = (a + 11 * h + 22 * l) ~/ 451;
  final month = (h + l - 7 * m + 114) ~/ 31;
  final day = (h + l - 7 * m + 114) % 31 + 1;
  return DateTime(year, month, day);
}

/// Gregorian date of a Hijri date in the tabular (civil) Islamic calendar.
DateTime hijriToGregorian(int hy, int hm, int hd) {
  final jdn = (11 * hy + 3) ~/ 30 + 354 * hy + 30 * hm - (hm - 1) ~/ 2 + hd + 1948440 - 385;
  // Julian day number → Gregorian (Fliegel & Van Flandern).
  var l = jdn + 68569;
  final n = 4 * l ~/ 146097;
  l = l - (146097 * n + 3) ~/ 4;
  final i = 4000 * (l + 1) ~/ 1461001;
  l = l - 1461 * i ~/ 4 + 31;
  final j = 80 * l ~/ 2447;
  final d = l - 2447 * j ~/ 80;
  l = j ~/ 11;
  final m = j + 2 - 12 * l;
  final y = 100 * (n - 49) + i + l;
  return DateTime(y, m, d);
}

/// Every occurrence of Hijri ([hm], [hd]) inside Gregorian [year] (usually
/// one; the Hijri year is ~11 days shorter, so sometimes two or none).
List<DateTime> hijriInGregorianYear(int hm, int hd, int year, {int offsetDays = 0}) {
  final approx = ((year - 622) * 33 / 32).floor();
  return [
    for (var hy = approx - 1; hy <= approx + 2; hy++)
      plusDays(hijriToGregorian(hy, hm, hd), offsetDays),
  ].where((g) => g.year == year).toList();
}
