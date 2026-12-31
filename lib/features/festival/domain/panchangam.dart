import 'dart:math' as math;

/// A stretch of the day in India time, in minutes after midnight.
class DaySpan {
  const DaySpan(this.start, this.end);
  final int start;
  final int end;

  @override
  String toString() => '${Panchangam.clock(start)} – ${Panchangam.clock(end)}';
}

/// One period of the Gowri panchangam: which of the eight kinds it is, and
/// when (minutes after midnight, India time; night periods after midnight
/// run past 1440).
class GowriSpan {
  const GowriSpan(this.kind, this.start, this.end);

  /// Index into [Panchangam.gowriTa] / [Panchangam.gowriEn].
  final int kind;
  final int start;
  final int end;

  /// Uthi, Amirtham, Laabam, Dhanam and Sugam are the good ones.
  bool get good => const {0, 1, 3, 4, 5}.contains(kind);
  String name(bool tamil) => (tamil ? Panchangam.gowriTa : Panchangam.gowriEn)[kind];
}

/// The daily almanac (panchangam) for one calendar day: weekday, tithi,
/// nakshatra, yoga and karana as they stand at sunrise, with sunrise, sunset
/// and the three daily periods (Rahu kalam, Yamagandam, Kuligai).
///
/// Everything is computed, not looked up: the sun and moon positions come
/// from standard astronomical series (sun ~0.01°, moon ~0.02°) with the
/// Lahiri ayanamsa, for Chennai. Changeover times are good to a few minutes;
/// elsewhere in Tamil Nadu sunrise differs by up to ~15 minutes. Printed
/// almanacs differ slightly among themselves, so treat this as a guide.
class Panchangam {
  Panchangam._({
    required this.date,
    required this.sunrise,
    required this.sunset,
    required this.tithi,
    required this.tithiEnds,
    required this.nakshatra,
    required this.nakshatraEnds,
    required this.yoga,
    required this.karana,
    required this.moonRasi,
  });

  /// Chennai.
  static const latitude = 13.0827, longitude = 80.2707;

  final DateTime date;

  /// Minutes after midnight, India time.
  final int sunrise;
  final int sunset;

  /// 0–29: 0–14 waxing (14 = full moon), 15–29 waning (29 = new moon).
  final int tithi;

  /// When the tithi / nakshatra at sunrise ends (India wall-clock time).
  final DateTime tithiEnds;

  /// 0 = Ashwini … 26 = Revati.
  final int nakshatra;
  final DateTime nakshatraEnds;

  /// 0–26.
  final int yoga;

  /// Index into [karanasTa] / [karanasEn].
  final int karana;

  /// The sign the moon is in at sunrise: 0 = Mesham … 11 = Meenam.
  final int moonRasi;

  // ---- Rasi palan (day guide for each moon sign)
  //
  // The traditional "chandra balam" rule: how a day goes for a sign depends
  // on which house the moon is passing through, counted from that sign. It
  // is a general guide read off the moon's position, not a personal
  // astrologer's forecast.
  static const rasisTa = ['மேஷம்', 'ரிஷபம்', 'மிதுனம்', 'கடகம்', 'சிம்மம்', 'கன்னி', 'துலாம்', 'விருச்சிகம்', 'தனுசு', 'மகரம்', 'கும்பம்', 'மீனம்'];
  static const rasisEn = ['Mesham', 'Rishabam', 'Mithunam', 'Kadagam', 'Simmam', 'Kanni', 'Thulam', 'Viruchigam', 'Dhanusu', 'Magaram', 'Kumbam', 'Meenam'];
  static const rasisWestern = ['Aries', 'Taurus', 'Gemini', 'Cancer', 'Leo', 'Virgo', 'Libra', 'Scorpio', 'Sagittarius', 'Capricorn', 'Aquarius', 'Pisces'];

  /// House (1–12) the moon is in today, counted from [rasi].
  int moonHouseFrom(int rasi) => (moonRasi - rasi + 12) % 12 + 1;

  /// The sign for which today is Chandrashtamam (moon in its 8th house).
  int get chandrashtamaRasi => (moonRasi + 5) % 12;

  /// 0 = good, 1 = average, 2 = be careful — for someone of moon sign [rasi].
  int rasiLevel(int rasi) => _houseLevel[moonHouseFrom(rasi) - 1];

  /// One-line guide for the day for moon sign [rasi].
  String rasiPalan(int rasi, bool tamil) => (tamil ? _palanTa : _palanEn)[moonHouseFrom(rasi) - 1];

  static const _houseLevel = [0, 1, 0, 2, 1, 0, 0, 2, 1, 0, 0, 2];
  static const _palanEn = [
    'A comfortable day; good for personal matters.',
    'Watch your spending and your words.',
    'Effort pays off; small gains are likely.',
    'The mind may be restless; put off big decisions.',
    'Plans may be delayed; be patient.',
    'Good for clearing dues and finishing pending work.',
    'Pleasant dealings; good for meetings and travel.',
    'Chandrashtamam: avoid new ventures, big purchases and arguments.',
    'Results come slowly; keep routine work going.',
    'Work goes well; good for career matters.',
    'Gains and good news; a favourable day for money matters.',
    'Expenses may rise; spend only on what is needed.',
  ];
  static const _palanTa = [
    'மன நிறைவான நாள்; சொந்த வேலைகளுக்கு ஏற்றது.',
    'செலவிலும் பேச்சிலும் கவனம் தேவை.',
    'முயற்சிகள் பலன் தரும்; சிறு லாபம் உண்டு.',
    'மனக்குழப்பம் வரலாம்; பெரிய முடிவுகளைத் தள்ளிப்போடுங்கள்.',
    'திட்டங்கள் தாமதமாகலாம்; பொறுமை தேவை.',
    'கடன், நிலுவை வேலைகளை முடிக்க நல்ல நாள்.',
    'இனிய சந்திப்புகள்; பயணம், பேச்சுவார்த்தைக்கு ஏற்றது.',
    'சந்திராஷ்டமம்: புதிய முயற்சி, பெரிய செலவு, வாக்குவாதம் தவிர்க்கவும்.',
    'பலன் மெதுவாக வரும்; வழக்கமான வேலைகளைத் தொடருங்கள்.',
    'தொழில், வேலையில் முன்னேற்றம் உண்டு.',
    'லாபமும் நல்ல செய்தியும்; பண விஷயங்களுக்கு சாதகமான நாள்.',
    'செலவு கூடலாம்; தேவையானவற்றுக்கு மட்டும் செலவிடுங்கள்.',
  ];

  /// 0 = Sunday … 6 = Saturday.
  int get weekday => date.weekday % 7;
  bool get waxing => tithi < 15;
  bool get isFullMoon => tithi == 14;
  bool get isNewMoon => tithi == 29;

  String tithiName(bool tamil) => isFullMoon
      ? (tamil ? 'பௌர்ணமி' : 'Pournami')
      : isNewMoon
          ? (tamil ? 'அமாவாசை' : 'Amavasai')
          : (tamil ? tithisTa : tithisEn)[tithi % 15];
  String pakshaName(bool tamil) => waxing ? (tamil ? 'வளர்பிறை' : 'Waxing') : (tamil ? 'தேய்பிறை' : 'Waning');
  String nakshatraName(bool tamil) => (tamil ? nakshatrasTa : nakshatrasEn)[nakshatra];
  String yogaName(bool tamil) => (tamil ? yogasTa : yogasEn)[yoga];
  String karanaName(bool tamil) => (tamil ? karanasTa : karanasEn)[karana];
  String weekdayName(bool tamil) => (tamil ? weekdaysTa : weekdaysEn)[weekday];

  /// A well-known observance falling on this day, if any (by the tithi or
  /// star at sunrise — temples may keep some of these a day either side).
  String? observance(bool tamil) {
    if (isNewMoon) return tamil ? 'அமாவாசை' : 'Amavasai (new moon)';
    if (isFullMoon) return tamil ? 'பௌர்ணமி' : 'Pournami (full moon)';
    if (tithi % 15 == 10) return tamil ? 'ஏகாதசி' : 'Ekadasi';
    if (tithi % 15 == 12) return tamil ? 'பிரதோஷம்' : 'Pradosham';
    if (tithi == 5) return tamil ? 'சஷ்டி விரதம்' : 'Sashti';
    if (tithi == 3) return tamil ? 'சதுர்த்தி' : 'Chaturthi';
    if (tithi == 18) return tamil ? 'சங்கடஹர சதுர்த்தி' : 'Sankatahara Chaturthi';
    if (nakshatra == 2) return tamil ? 'கிருத்திகை' : 'Kiruthigai';
    return null;
  }

  // Which eighth of the daytime each period takes, Sunday … Saturday.
  static const _rahu = [8, 2, 7, 5, 6, 4, 3], _yama = [5, 4, 3, 2, 1, 7, 6], _kuligai = [7, 6, 5, 4, 3, 2, 1];

  DaySpan _eighth(int n) {
    final len = (sunset - sunrise) / 8;
    return DaySpan((sunrise + len * (n - 1)).round(), (sunrise + len * n).round());
  }

  DaySpan get rahuKalam => _eighth(_rahu[weekday]);
  DaySpan get yamagandam => _eighth(_yama[weekday]);
  DaySpan get kuligai => _eighth(_kuligai[weekday]);

  // ---- Nalla neram (good time)

  /// The traditional weekday "Nalla neram" printed on Tamil daily calendars:
  /// fixed clock times for each weekday, Sunday … Saturday, as
  /// (morning, evening) in minutes after midnight. Calendars from different
  /// publishers occasionally differ on a slot.
  static const _nallaNeram = <(int, int)>[
    (7 * 60 + 30, 15 * 60 + 30), // Sun 7:30–8:30 AM, 3:30–4:30 PM
    (6 * 60 + 30, 16 * 60 + 30), // Mon 6:30–7:30 AM, 4:30–5:30 PM
    (7 * 60 + 30, 16 * 60 + 30), // Tue 7:30–8:30 AM, 4:30–5:30 PM
    (9 * 60 + 30, 16 * 60 + 30), // Wed 9:30–10:30 AM, 4:30–5:30 PM
    (10 * 60 + 30, 18 * 60 + 30), // Thu 10:30–11:30 AM, 6:30–7:30 PM
    (9 * 60 + 30, 16 * 60 + 30), // Fri 9:30–10:30 AM, 4:30–5:30 PM
    (7 * 60 + 30, 16 * 60 + 30), // Sat 7:30–8:30 AM, 4:30–5:30 PM
  ];

  DaySpan get nallaNeramMorning => DaySpan(_nallaNeram[weekday].$1, _nallaNeram[weekday].$1 + 60);
  DaySpan get nallaNeramEvening => DaySpan(_nallaNeram[weekday].$2, _nallaNeram[weekday].$2 + 60);

  // ---- Gowri panchangam
  //
  // Day (sunrise → sunset) and night (sunset → next sunrise) are each cut
  // into eight equal periods; which kind each one is depends on the weekday.
  // Order as published in the Pambu Panchangam (checked against two almanac
  // sites for all seven weekdays).
  static const gowriTa = ['உத்தி', 'அமிர்தம்', 'ரோகம்', 'லாபம்', 'தனம்', 'சுகம்', 'சோரம்', 'விஷம்'];
  static const gowriEn = ['Uthi', 'Amirtham', 'Rogam', 'Laabam', 'Dhanam', 'Sugam', 'Soram', 'Visham'];
  static const _gowriDay = [
    [0, 1, 2, 3, 4, 5, 6, 7],
    [1, 7, 2, 3, 4, 5, 6, 0],
    [2, 3, 4, 5, 6, 0, 7, 1],
    [3, 4, 5, 6, 7, 0, 1, 2],
    [4, 5, 6, 0, 1, 7, 2, 3],
    [5, 6, 0, 7, 1, 2, 3, 4],
    [6, 0, 7, 1, 2, 3, 4, 5],
  ];
  static const _gowriNight = [
    [4, 5, 6, 7, 0, 1, 2, 3],
    [5, 6, 0, 1, 7, 2, 3, 4],
    [6, 0, 7, 1, 2, 3, 4, 5],
    [0, 1, 2, 3, 4, 5, 6, 7],
    [1, 7, 2, 3, 4, 5, 6, 0],
    [2, 3, 4, 5, 6, 0, 7, 1],
    [3, 4, 5, 6, 0, 7, 1, 6],
  ];

  List<GowriSpan> _gowri(List<int> kinds, int from, int to) {
    final len = (to - from) / 8;
    return [for (var i = 0; i < 8; i++) GowriSpan(kinds[i], (from + len * i).round(), (from + len * (i + 1)).round())];
  }

  /// The eight Gowri periods of the daytime, in order.
  List<GowriSpan> get gowriDay => _gowri(_gowriDay[weekday], sunrise, sunset);

  /// The eight Gowri periods of the night, up to the next sunrise.
  List<GowriSpan> get gowriNight =>
      _gowri(_gowriNight[weekday], sunset, 1440 + of(DateTime(date.year, date.month, date.day + 1)).sunrise);

  /// "6:32 AM" for minutes after midnight.
  static String clock(int minutes) {
    final m = minutes % 1440, h = m ~/ 60, h12 = h % 12 == 0 ? 12 : h % 12;
    return '$h12:${(m % 60).toString().padLeft(2, '0')} ${h < 12 ? 'AM' : 'PM'}';
  }

  static const weekdaysTa = ['ஞாயிறு', 'திங்கள்', 'செவ்வாய்', 'புதன்', 'வியாழன்', 'வெள்ளி', 'சனி'];
  static const weekdaysEn = ['Sunday', 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday'];
  static const tithisTa = ['பிரதமை', 'துவிதியை', 'திருதியை', 'சதுர்த்தி', 'பஞ்சமி', 'சஷ்டி', 'சப்தமி', 'அஷ்டமி', 'நவமி', 'தசமி', 'ஏகாதசி', 'துவாதசி', 'திரயோதசி', 'சதுர்த்தசி', 'பௌர்ணமி'];
  static const tithisEn = ['Prathamai', 'Dvitiyai', 'Tritiyai', 'Chaturthi', 'Panchami', 'Sashti', 'Saptami', 'Ashtami', 'Navami', 'Dasami', 'Ekadasi', 'Dvadasi', 'Trayodasi', 'Chaturdasi', 'Pournami'];
  static const nakshatrasTa = [
    'அசுவினி', 'பரணி', 'கார்த்திகை', 'ரோகிணி', 'மிருகசீரிடம்', 'திருவாதிரை', 'புனர்பூசம்', 'பூசம்', 'ஆயில்யம்',
    'மகம்', 'பூரம்', 'உத்திரம்', 'அஸ்தம்', 'சித்திரை', 'சுவாதி', 'விசாகம்', 'அனுஷம்', 'கேட்டை',
    'மூலம்', 'பூராடம்', 'உத்திராடம்', 'திருவோணம்', 'அவிட்டம்', 'சதயம்', 'பூரட்டாதி', 'உத்திரட்டாதி', 'ரேவதி', //
  ];
  static const nakshatrasEn = [
    'Ashwini', 'Bharani', 'Karthigai', 'Rohini', 'Mirugasirisham', 'Thiruvathirai', 'Punarpoosam', 'Poosam', 'Ayilyam',
    'Magam', 'Pooram', 'Uthiram', 'Hastham', 'Chithirai', 'Swathi', 'Visakam', 'Anusham', 'Kettai',
    'Moolam', 'Pooradam', 'Uthiradam', 'Thiruvonam', 'Avittam', 'Sathayam', 'Poorattathi', 'Uthirattathi', 'Revathi', //
  ];
  static const yogasTa = [
    'விஷ்கம்பம்', 'பிரீதி', 'ஆயுஷ்மான்', 'சௌபாக்கியம்', 'சோபனம்', 'அதிகண்டம்', 'சுகர்மம்', 'திருதி', 'சூலம்',
    'கண்டம்', 'விருத்தி', 'துருவம்', 'வியாகாதம்', 'ஹர்ஷணம்', 'வஜ்ரம்', 'சித்தி', 'வியதீபாதம்', 'வரியான்',
    'பரிகம்', 'சிவம்', 'சித்தம்', 'சாத்தியம்', 'சுபம்', 'சுப்பிரம்', 'பிராமியம்', 'ஐந்திரம்', 'வைதிருதி', //
  ];
  static const yogasEn = [
    'Vishkambha', 'Priti', 'Ayushman', 'Saubhagya', 'Shobhana', 'Atiganda', 'Sukarma', 'Dhriti', 'Shula',
    'Ganda', 'Vriddhi', 'Dhruva', 'Vyaghata', 'Harshana', 'Vajra', 'Siddhi', 'Vyatipata', 'Variyan',
    'Parigha', 'Shiva', 'Siddha', 'Sadhya', 'Shubha', 'Shukla', 'Brahma', 'Indra', 'Vaidhriti', //
  ];
  static const karanasTa = ['பவம்', 'பாலவம்', 'கௌலவம்', 'தைதுலம்', 'கரசை', 'வணிசை', 'பத்திரை', 'சகுனி', 'சதுஷ்பாதம்', 'நாகவம்', 'கிம்ஸ்துக்னம்'];
  static const karanasEn = ['Bava', 'Balava', 'Kaulava', 'Taitila', 'Garaja', 'Vanija', 'Vishti (Bhadra)', 'Shakuni', 'Chatushpada', 'Naga', 'Kimstughna'];

  static final _cache = <int, Panchangam>{};

  /// The almanac for calendar day [d].
  static Panchangam of(DateTime d) {
    final day = DateTime.utc(d.year, d.month, d.day);
    final n = day.millisecondsSinceEpoch ~/ 86400000;
    return _cache.putIfAbsent(n, () {
      final jd0 = n + 2440587.5; // 00:00 UT of that date
      final (rise, set) = _sunTimes(jd0);
      // Sunrise in India time → Julian day (UT).
      final jd = jd0 + (rise - 330) / 1440;
      final phase = _phase(jd), moon = _moon(jd), sum = _norm(_sun(jd) + moon);
      final k = (phase / 6).floor() % 60;
      return Panchangam._(
        date: DateTime(d.year, d.month, d.day),
        sunrise: rise.round(),
        sunset: set.round(),
        tithi: (phase / 12).floor() % 30,
        tithiEnds: _ends(jd, _phase, 12),
        nakshatra: (moon / (360 / 27)).floor() % 27,
        nakshatraEnds: _ends(jd, _moon, 360 / 27),
        yoga: (sum / (360 / 27)).floor() % 27,
        karana: k == 0 ? 10 : (k >= 57 ? k - 50 : (k - 1) % 7),
        moonRasi: (moon / 30).floor() % 12,
      );
    });
  }

  static double _rad(double deg) => deg * math.pi / 180;
  static double _norm(double deg) {
    final x = deg % 360;
    return x < 0 ? x + 360 : x;
  }

  static double _t(double jd) => (jd - 2451545.0) / 36525.0;
  static double _ayanamsa(double jd) => 23.853 + 1.396971 * _t(jd);

  /// Sun's apparent tropical longitude.
  static double _sunTropical(double jd) {
    final t = _t(jd);
    final l0 = 280.46646 + 36000.76983 * t + 0.0003032 * t * t;
    final m = _rad(357.52911 + 35999.05029 * t - 0.0001537 * t * t);
    final c = (1.914602 - 0.004817 * t - 0.000014 * t * t) * math.sin(m) + (0.019993 - 0.000101 * t) * math.sin(2 * m) + 0.000289 * math.sin(3 * m);
    return _norm(l0 + c - 0.00569 - 0.00478 * math.sin(_rad(125.04 - 1934.136 * t)));
  }

  // [coefficient in 1e-6°, D, M, M', F] — the largest terms of the moon's longitude.
  static const _moonTerms = <List<int>>[
    [6288774, 0, 0, 1, 0], [1274027, 2, 0, -1, 0], [658314, 2, 0, 0, 0], [213618, 0, 0, 2, 0], [-185116, 0, 1, 0, 0],
    [-114332, 0, 0, 0, 2], [58793, 2, 0, -2, 0], [57066, 2, -1, -1, 0], [53322, 2, 0, 1, 0], [45758, 2, -1, 0, 0],
    [-40923, 0, 1, -1, 0], [-34720, 1, 0, 0, 0], [-30383, 0, 1, 1, 0], [15327, 2, 0, 0, -2], [-12528, 0, 0, 1, 2],
    [10980, 0, 0, 1, -2], [10675, 4, 0, -1, 0], [10034, 0, 0, 3, 0], [8548, 4, 0, -2, 0], [-7888, 2, 1, -1, 0],
    [-6766, 2, 1, 0, 0], [-5163, 1, 0, -1, 0], [4987, 1, 1, 0, 0], [4036, 2, -1, 1, 0], [3994, 2, 0, 2, 0],
    [3861, 4, 0, 0, 0], [3665, 2, 0, -3, 0], [-2689, 0, 1, -2, 0], [-2602, 2, 0, -1, 2], [2390, 2, -1, -2, 0],
    [-2348, 1, 0, 1, 0], [2236, 2, -2, 0, 0], [-2120, 0, 1, 2, 0], [-2069, 0, 2, 0, 0], [2048, 2, -2, -1, 0], //
  ];

  static double _moonTropical(double jd) {
    final t = _t(jd);
    final lp = 218.3164477 + 481267.88123421 * t - 0.0015786 * t * t;
    final d = _rad(297.8501921 + 445267.1114034 * t - 0.0018819 * t * t);
    final m = _rad(357.5291092 + 35999.0502909 * t - 0.0001536 * t * t);
    final mp = _rad(134.9633964 + 477198.8675055 * t + 0.0087414 * t * t);
    final f = _rad(93.2720950 + 483202.0175233 * t - 0.0036539 * t * t);
    final e = 1 - 0.002516 * t - 0.0000074 * t * t;
    var sum = 0.0;
    for (final [c, kd, km, kmp, kf] in _moonTerms) {
      final ecc = km == 0 ? 1.0 : (km.abs() == 1 ? e : e * e);
      sum += c * ecc * math.sin(kd * d + km * m + kmp * mp + kf * f);
    }
    return _norm(lp + sum / 1e6);
  }

  /// Sidereal longitudes, and the moon's lead over the sun (0–360).
  static double _sun(double jd) => _norm(_sunTropical(jd) - _ayanamsa(jd));
  static double _moon(double jd) => _norm(_moonTropical(jd) - _ayanamsa(jd));
  static double _phase(double jd) => _norm(_moonTropical(jd) - _sunTropical(jd));

  /// When [angle] (steadily increasing) next reaches a multiple of [span]
  /// after [jd], as India wall-clock time.
  static DateTime _ends(double jd, double Function(double) angle, double span) {
    final a0 = angle(jd), need = ((a0 / span).floor() + 1) * span - a0;
    double moved(double x) => _norm(angle(x) - a0);
    var lo = jd, hi = jd + 1.5;
    for (var i = 0; i < 40; i++) {
      final mid = (lo + hi) / 2;
      if (moved(mid) < need) {
        lo = mid;
      } else {
        hi = mid;
      }
    }
    final ms = ((hi - 2440587.5) * 86400000).round() + 330 * 60000;
    final u = DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true);
    return DateTime(u.year, u.month, u.day, u.hour, u.minute);
  }

  /// Sunrise and sunset in minutes after midnight, India time, for the date
  /// whose 00:00 UT is [jd0].
  static (double, double) _sunTimes(double jd0) {
    final jd = jd0 + 0.27; // about local noon in India
    final t = _t(jd);
    final lam = _rad(_sunTropical(jd)), eps = _rad(23.439291 - 0.0130042 * t);
    final dec = math.asin(math.sin(eps) * math.sin(lam));
    final ra = math.atan2(math.cos(eps) * math.sin(lam), math.cos(lam)) * 180 / math.pi;
    final l0 = _norm(280.46646 + 36000.76983 * t);
    var eot = l0 - 0.0057183 - _norm(ra); // degrees
    eot = (eot + 540) % 360 - 180;
    final noon = 720 - 4 * longitude - 4 * eot + 330; // minutes, India time
    final lat = _rad(latitude);
    // Almanac convention: the moment the sun's centre is on the horizon (no
    // allowance for refraction), which is what printed panchangams use. It is
    // 3–4 minutes later at sunrise / earlier at sunset than the "visible" times.
    final h = math.acos(-math.tan(lat) * math.tan(dec)) * 180 / math.pi;
    return (noon - 4 * h, noon + 4 * h);
  }
}
