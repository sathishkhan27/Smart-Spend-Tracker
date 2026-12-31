import 'dart:math' as math;

/// A day in the Tamil (solar) calendar.
class TamilDate {
  const TamilDate(this.month, this.day);

  /// 0 = Chithirai … 11 = Panguni.
  final int month;
  final int day;

  String get monthTa => TamilCalendar.monthsTa[month];
  String get monthEn => TamilCalendar.monthsEn[month];

  @override
  bool operator ==(Object other) => other is TamilDate && other.month == month && other.day == day;

  @override
  int get hashCode => Object.hash(month, day);

  @override
  String toString() => '$monthEn $day';
}

/// Tamil solar calendar dates, computed from the sun's position.
///
/// A Tamil month begins on the day the sun enters the next sidereal sign
/// (rasi) before sunset. The sun's longitude comes from a standard
/// low-precision formula (good to about 0.01°) with the Lahiri ayanamsa, and
/// sunset is taken as 18:00 India time. Printed almanacs (panchangam) differ
/// among themselves in how they treat a transit close to sunset, so a month's
/// first day — and with it that month's day numbers — can differ by one day
/// from a given almanac.
abstract final class TamilCalendar {
  static const monthsTa = ['சித்திரை', 'வைகாசி', 'ஆனி', 'ஆடி', 'ஆவணி', 'புரட்டாசி', 'ஐப்பசி', 'கார்த்திகை', 'மார்கழி', 'தை', 'மாசி', 'பங்குனி'];
  static const monthsEn = ['Chithirai', 'Vaikasi', 'Aani', 'Aadi', 'Aavani', 'Purattasi', 'Aippasi', 'Karthigai', 'Margazhi', 'Thai', 'Maasi', 'Panguni'];

  /// Sun, Mon … Sat.
  static const weekdaysTa = ['ஞா', 'தி', 'செ', 'பு', 'வி', 'வெ', 'ச'];

  static final _rasiCache = <int, int>{};

  static int _dayNumber(DateTime d) => DateTime.utc(d.year, d.month, d.day).millisecondsSinceEpoch ~/ 86400000;

  /// Sidereal sign (0 = Mesha … 11 = Meena) the sun is in at sunset in
  /// India on calendar day [d].
  static int rasiAtSunset(DateTime d) => _rasiCache.putIfAbsent(_dayNumber(d), () {
        // 18:00 IST = 12:30 UT. Julian day of that instant.
        final jd = _dayNumber(d) + 2440587.5 + 12.5 / 24;
        return (siderealSunLongitude(jd) / 30).floor() % 12;
      });

  /// The sun's sidereal longitude (degrees, 0–360) at Julian day [jd].
  static double siderealSunLongitude(double jd) {
    final t = (jd - 2451545.0) / 36525.0;
    double rad(double deg) => deg * math.pi / 180;
    final l0 = 280.46646 + 36000.76983 * t + 0.0003032 * t * t;
    final m = rad(357.52911 + 35999.05029 * t - 0.0001537 * t * t);
    final c = (1.914602 - 0.004817 * t - 0.000014 * t * t) * math.sin(m) + (0.019993 - 0.000101 * t) * math.sin(2 * m) + 0.000289 * math.sin(3 * m);
    final apparent = l0 + c - 0.00569 - 0.00478 * math.sin(rad(125.04 - 1934.136 * t));
    // Lahiri ayanamsa: about 23.853° at 2000, growing ~50.29″ a year.
    final ayanamsa = 23.853 + 1.396971 * t;
    final lon = (apparent - ayanamsa) % 360;
    return lon < 0 ? lon + 360 : lon;
  }

  /// The Tamil date of Gregorian calendar day [d].
  static TamilDate of(DateTime d) {
    final day = DateTime(d.year, d.month, d.day);
    final rasi = rasiAtSunset(day);
    var n = 1;
    // Walk back to the first day of this Tamil month (months are 29–32 days).
    while (n < 33 && rasiAtSunset(DateTime(day.year, day.month, day.day - n)) == rasi) {
      n++;
    }
    return TamilDate(rasi, n);
  }

  /// Gregorian date of the first day of Tamil [month] that starts in
  /// Gregorian [year] (e.g. month 9 = Thai → Thai Pongal).
  static DateTime? monthStart(int month, int year) {
    for (var d = DateTime(year); d.year == year; d = DateTime(d.year, d.month, d.day + 1)) {
      final t = of(d);
      if (t.month == month && t.day == 1) return d;
    }
    return null;
  }
}
