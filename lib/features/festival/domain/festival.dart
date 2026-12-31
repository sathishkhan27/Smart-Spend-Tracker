import 'dart:ui' show Color;

enum FestivalCategory { tamil, indian, islamic, christian, international }

/// Which language festival greetings are shown in.
enum FestivalLanguage {
  both('Tamil + English'),
  tamil('தமிழ்'),
  english('English');

  const FestivalLanguage(this.label);
  final String label;

  static FestivalLanguage parse(String? s) => values.firstWhere((v) => v.name == s, orElse: () => both);
}

/// How a festival's date is found for a given year.
sealed class DateRule {
  const DateRule();
}

/// Same Gregorian day every year, with optional known exceptions
/// (e.g. Thai Pongal: 14 Jan, but 15 Jan in some years).
class FixedDate extends DateRule {
  const FixedDate(this.month, this.day, {this.exceptions = const {}});
  final int month;
  final int day;

  /// year → (month, day)
  final Map<int, (int, int)> exceptions;
}

/// Days relative to Easter Sunday (computed).
class EasterOffset extends DateRule {
  const EasterOffset(this.days);
  final int days;
}

/// Islamic (Hijri) date, from the tabular calendar. The real date follows
/// the regional moon sighting, so it can differ by a day: correct it with
/// the remote calendar.
class HijriDate extends DateRule {
  const HijriDate(this.month, this.day);
  final int month;
  final int day;
}

/// Lunisolar festivals whose dates come from a maintained per-year list
/// (bundled seed + remote calendar). No date for a year = not shown.
class ListedDate extends DateRule {
  const ListedDate(this.dates);

  /// year → (month, day)
  final Map<int, (int, int)> dates;
}

/// Days after another festival (e.g. Mattu Pongal = Pongal + 1).
class AfterFestival extends DateRule {
  const AfterFestival(this.festivalId, this.days);
  final String festivalId;
  final int days;
}

class FestivalText {
  const FestivalText({
    required this.nameTa,
    required this.nameEn,
    required this.greetTa,
    required this.greetEn,
    required this.wishTa,
    required this.wishEn,
  });

  final String nameTa;
  final String nameEn;

  /// Short greeting (splash headline, header title, push title).
  final String greetTa;
  final String greetEn;

  /// Detailed wish (splash sub-line, header sub-line, push body).
  final String wishTa;
  final String wishEn;

  FestivalText merge(Map<String, dynamic>? o) => o == null
      ? this
      : FestivalText(
          nameTa: _s(o['nameTa']) ?? nameTa,
          nameEn: _s(o['nameEn']) ?? nameEn,
          greetTa: _s(o['greetingTa']) ?? greetTa,
          greetEn: _s(o['greetingEn']) ?? greetEn,
          wishTa: _s(o['wishTa']) ?? wishTa,
          wishEn: _s(o['wishEn']) ?? wishEn,
        );

  static String? _s(Object? v) => v is String && v.trim().isNotEmpty ? v : null;
}

/// Three-colour identity of a festival (background top → bottom, accent).
class FestivalPalette {
  const FestivalPalette(this.top, this.bottom, this.accent, {this.lightBackground = false});
  final Color top;
  final Color bottom;
  final Color accent;

  /// true = dark text on a light background.
  final bool lightBackground;

  Color get onBackground => lightBackground ? const Color(0xFF1B2A41) : const Color(0xFFFFFFFF);
}

/// A festival the app knows how to celebrate.
class FestivalDef {
  const FestivalDef({
    required this.id,
    required this.category,
    required this.rule,
    required this.text,
    required this.palette,
    this.priority = 50,
    this.days = 1,
    this.region = 'India',
    this.scene,
    this.solemn = false,
  });

  final String id;
  final FestivalCategory category;
  final DateRule rule;
  final FestivalText text;
  final FestivalPalette palette;

  /// Higher wins when festivals overlap.
  final int priority;

  /// How many days the theme stays on, starting on the festival date.
  final int days;
  final String region;

  /// Artwork id (defaults to [id]); remote "custom" festivals reuse one.
  final String? scene;

  /// Days of remembrance: no celebratory wording or effects.
  final bool solemn;

  String get sceneId => scene ?? id;
}

/// One festival in one year, with everything resolved (dates, wording,
/// colours, remote overrides).
class FestivalOccurrence {
  const FestivalOccurrence({
    required this.def,
    required this.year,
    required this.start,
    required this.end,
    required this.text,
    required this.palette,
    required this.priority,
    this.provisional = false,
    this.notify = true,
    this.splashImageUrl,
    this.headerImageUrl,
  });

  final FestivalDef def;
  final int year;

  /// First and last day (dates only, India time), inclusive.
  final DateTime start;
  final DateTime end;
  final FestivalText text;
  final FestivalPalette palette;
  final int priority;

  /// Date not officially confirmed (lunar / listed dates without a remote
  /// confirmation).
  final bool provisional;
  final bool notify;

  /// Optional remote artwork replacing the built-in illustration.
  final String? splashImageUrl;
  final String? headerImageUrl;

  String get id => def.id;
  String get key => '${def.id}_$year';
  int get days => end.difference(start).inDays + 1;

  bool activeOn(DateTime day) {
    final d = DateTime(day.year, day.month, day.day);
    return !d.isBefore(start) && !d.isAfter(end);
  }

  /// "{year}" and "{next}" in wording become the occurrence's year / the
  /// year after (New Year greetings update by themselves).
  String fill(String s) => s.replaceAll('{year}', '$year').replaceAll('{next}', '${year + 1}');

  String greeting(FestivalLanguage l) => fill(l == FestivalLanguage.english ? text.greetEn : text.greetTa);

  /// Second line: the other language's greeting in "both" mode.
  String? greetingAlt(FestivalLanguage l) => l == FestivalLanguage.both ? fill(text.greetEn) : null;
  String wish(FestivalLanguage l) => fill(l == FestivalLanguage.english ? text.wishEn : text.wishTa);
  String name(FestivalLanguage l) => fill(l == FestivalLanguage.english ? text.nameEn : text.nameTa);
}
