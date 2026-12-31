import 'dart:ui' show Color;

import 'festival.dart';

FestivalPalette _p(int top, int bottom, int accent, {bool light = false}) =>
    FestivalPalette(Color(top), Color(bottom), Color(accent), lightBackground: light);

FestivalText _t(String nameTa, String nameEn, String greetTa, String greetEn, String wishTa, String wishEn) =>
    FestivalText(nameTa: nameTa, nameEn: nameEn, greetTa: greetTa, greetEn: greetEn, wishTa: wishTa, wishEn: wishEn);

/// The built-in festival list: date rules, wording, colours and priority.
///
/// Dates:
///  * fixed and Easter-based dates are computed for any year;
///  * Islamic dates come from the tabular Hijri calendar and can be a day
///    off the regional moon sighting — correct them remotely;
///  * lunisolar Hindu / Tamil dates ([ListedDate]) are a per-year list. The
///    bundled seed covers only the years below and is PROVISIONAL: confirm
///    each year's dates in the remote calendar (`app_config/festivals`).
abstract final class FestivalCatalog {
  static FestivalDef? byId(String id) => all.where((d) => d.id == id).firstOrNull;

  static const _tn = 'Tamil Nadu';

  static final List<FestivalDef> all = [
    // ------------------------------------------------------------ Tamil
    FestivalDef(
      id: 'pongal',
      category: FestivalCategory.tamil,
      region: _tn,
      priority: 120,
      // Thai Pongal: 1st of Thai (solar). 14 Jan, 15 Jan in some years.
      rule: const FixedDate(1, 14, exceptions: {2027: (1, 15), 2028: (1, 15)}),
      palette: _p(0xFFFFE9A8, 0xFFFF9D2E, 0xFF2E7D32, light: true),
      text: _t('பொங்கல்', 'Pongal', 'இனிய பொங்கல் நல்வாழ்த்துகள்!', 'Happy Pongal!',
          'உங்கள் வாழ்வில் மகிழ்ச்சியும், செழிப்பும், ஆரோக்கியமும் பொங்கட்டும்!', 'May joy, prosperity and good health overflow in your life!'),
    ),
    FestivalDef(
      id: 'mattu_pongal',
      category: FestivalCategory.tamil,
      region: _tn,
      priority: 118,
      rule: const AfterFestival('pongal', 1),
      palette: _p(0xFFE8F5C8, 0xFF8BC34A, 0xFFB5651D, light: true),
      text: _t('மாட்டுப் பொங்கல்', 'Mattu Pongal', 'இனிய மாட்டுப் பொங்கல் நல்வாழ்த்துகள்!', 'Happy Mattu Pongal!',
          'உழவுக்குத் துணை நிற்கும் கால்நடைகளைப் போற்றுவோம்; வளம் பெருகட்டும்!', 'Honouring the cattle that stand by our farmers. May abundance grow!'),
    ),
    FestivalDef(
      id: 'kaanum_pongal',
      category: FestivalCategory.tamil,
      region: _tn,
      priority: 116,
      rule: const AfterFestival('pongal', 2),
      palette: _p(0xFFB3E5FC, 0xFFFFCC80, 0xFFE65100, light: true),
      text: _t('காணும் பொங்கல்', 'Kaanum Pongal', 'இனிய காணும் பொங்கல் நல்வாழ்த்துகள்!', 'Happy Kaanum Pongal!',
          'உறவுகளுடன் கூடி மகிழும் இந்நாள் இனிமை நிறைந்ததாக அமையட்டும்!', 'A day for family and friends. May it be filled with sweetness!'),
    ),
    FestivalDef(
      id: 'tamil_new_year',
      category: FestivalCategory.tamil,
      region: _tn,
      priority: 120,
      rule: const FixedDate(4, 14),
      palette: _p(0xFF0F5132, 0xFF1E7D4F, 0xFFF5C542),
      text: _t('தமிழ் புத்தாண்டு', 'Tamil New Year', 'இனிய தமிழ் புத்தாண்டு நல்வாழ்த்துகள்!', 'Happy Tamil New Year!',
          'இந்த புதிய ஆண்டு உங்கள் வாழ்வில் புதிய நம்பிக்கைகளையும் வெற்றிகளையும் கொண்டு வரட்டும்!', 'May this new year bring new hope and success to your life!'),
    ),
    FestivalDef(
      id: 'chithirai',
      category: FestivalCategory.tamil,
      region: _tn,
      priority: 105,
      rule: const ListedDate({2027: (4, 20)}),
      palette: _p(0xFF7A1F3D, 0xFFC2185B, 0xFFFFD54F),
      text: _t('சித்திரைத் திருவிழா', 'Chithirai Festival', 'இனிய சித்திரைத் திருவிழா நல்வாழ்த்துகள்!', 'Happy Chithirai Festival!',
          'மீனாட்சி அம்மன் அருளால் உங்கள் வாழ்வில் நலமும் வளமும் பெருகட்டும்!', 'May grace bring wellbeing and prosperity to your life!'),
    ),
    FestivalDef(
      id: 'aadi_perukku',
      category: FestivalCategory.tamil,
      region: _tn,
      priority: 105,
      rule: const FixedDate(8, 3),
      palette: _p(0xFF0277BD, 0xFF4FC3F7, 0xFFFFEB3B),
      text: _t('ஆடிப்பெருக்கு', 'Aadi Perukku', 'இனிய ஆடிப்பெருக்கு நல்வாழ்த்துகள்!', 'Happy Aadi Perukku!',
          'நதி பெருகுவது போல் உங்கள் வாழ்வில் வளமும் மகிழ்ச்சியும் பெருகட்டும்!', 'Like the rising river, may prosperity and joy rise in your life!'),
    ),
    FestivalDef(
      id: 'deepavali',
      category: FestivalCategory.tamil,
      region: _tn,
      priority: 125,
      rule: const ListedDate({2027: (10, 28)}),
      palette: _p(0xFF2A0845, 0xFF6441A5, 0xFFFFB300),
      text: _t('தீபாவளி', 'Deepavali', 'இனிய தீபாவளி நல்வாழ்த்துகள்!', 'Happy Deepavali!',
          'உங்கள் வாழ்க்கையில் ஒளியும் மகிழ்ச்சியும் என்றும் நிறைந்திருக்கட்டும்!', 'May light and happiness always fill your life!'),
    ),
    FestivalDef(
      id: 'karthigai_deepam',
      category: FestivalCategory.tamil,
      region: _tn,
      priority: 115,
      rule: const ListedDate({2027: (12, 12)}),
      palette: _p(0xFF1A0F2E, 0xFF4A1942, 0xFFFF8F00),
      text: _t('கார்த்திகை தீபம்', 'Karthigai Deepam', 'இனிய கார்த்திகை தீபத் திருநாள் வாழ்த்துகள்!', 'Happy Karthigai Deepam!',
          'தீப ஒளி உங்கள் வாழ்வின் இருளை நீக்கி நலம் தரட்டும்!', 'May the light of the lamps drive away darkness and bring wellbeing!'),
    ),

    // ----------------------------------------------------------- Indian
    FestivalDef(
      id: 'republic_day',
      category: FestivalCategory.indian,
      priority: 100,
      rule: const FixedDate(1, 26),
      palette: _p(0xFFFF9933, 0xFF138808, 0xFF0A3D91),
      text: _t('குடியரசு தினம்', 'Republic Day', 'இனிய குடியரசு தின வாழ்த்துகள்!', 'Happy Republic Day!',
          'நம் அரசியலமைப்பின் பெருமையைப் போற்றுவோம். ஜெய் ஹிந்த்!', 'Celebrating the pride of our Constitution. Jai Hind!'),
    ),
    FestivalDef(
      id: 'maha_shivaratri',
      category: FestivalCategory.indian,
      priority: 90,
      rule: const ListedDate({2027: (3, 6)}),
      palette: _p(0xFF0B1B3A, 0xFF24437A, 0xFFB3E5FC),
      text: _t('மகா சிவராத்திரி', 'Maha Shivaratri', 'இனிய மகா சிவராத்திரி வாழ்த்துகள்!', 'Happy Maha Shivaratri!',
          'சிவபெருமானின் அருள் உங்களுக்கு அமைதியும் வலிமையும் தரட்டும்!', 'May Lord Shiva bless you with peace and strength!'),
    ),
    FestivalDef(
      id: 'holi',
      category: FestivalCategory.indian,
      priority: 90,
      rule: const ListedDate({2027: (3, 22)}),
      palette: _p(0xFFFFF3E0, 0xFFFFE0F0, 0xFFE91E63, light: true),
      text: _t('ஹோலி', 'Holi', 'இனிய ஹோலி வாழ்த்துகள்!', 'Happy Holi!',
          'வண்ணங்கள் போல உங்கள் வாழ்வு மகிழ்ச்சியால் நிறையட்டும்!', 'May your life be as colourful and joyful as the festival!'),
    ),
    FestivalDef(
      id: 'ugadi',
      category: FestivalCategory.indian,
      priority: 85,
      rule: const ListedDate({2027: (4, 7)}),
      palette: _p(0xFFFFF8E1, 0xFFDCEDC8, 0xFF558B2F, light: true),
      text: _t('உகாதி', 'Ugadi', 'இனிய உகாதி நல்வாழ்த்துகள்!', 'Happy Ugadi!',
          'புத்தாண்டு உங்களுக்கு நலமும் வளமும் தரட்டும்!', 'May the new year bring you health and prosperity!'),
    ),
    FestivalDef(
      id: 'vishu',
      category: FestivalCategory.indian,
      region: 'Kerala',
      priority: 85,
      rule: const FixedDate(4, 14, exceptions: {2027: (4, 15)}),
      palette: _p(0xFFFFF59D, 0xFFFFD54F, 0xFF33691E, light: true),
      text: _t('விஷு', 'Vishu', 'இனிய விஷு நல்வாழ்த்துகள்!', 'Happy Vishu!',
          'விஷுக்கணி போல உங்கள் ஆண்டு மங்கலமாக அமையட்டும்!', 'May your year be as auspicious as the Vishukkani!'),
    ),
    FestivalDef(
      id: 'raksha_bandhan',
      category: FestivalCategory.indian,
      priority: 85,
      rule: const ListedDate({2027: (8, 17)}),
      palette: _p(0xFFFCE4EC, 0xFFFFCCBC, 0xFFD81B60, light: true),
      text: _t('ரக்ஷா பந்தன்', 'Raksha Bandhan', 'இனிய ரக்ஷா பந்தன் வாழ்த்துகள்!', 'Happy Raksha Bandhan!',
          'சகோதர பாசம் என்றும் நிலைத்திருக்கட்டும்!', 'May the bond between brothers and sisters stay strong forever!'),
    ),
    FestivalDef(
      id: 'independence_day',
      category: FestivalCategory.indian,
      priority: 100,
      rule: const FixedDate(8, 15),
      palette: _p(0xFF0A2A66, 0xFF123C8C, 0xFFFF9933),
      text: _t('சுதந்திர தினம்', 'Independence Day', 'இனிய சுதந்திர தின வாழ்த்துகள்!', 'Happy Independence Day!',
          'சுதந்திரத்தின் பெருமையைப் போற்றுவோம். ஜெய் ஹிந்த்!', 'Celebrating the pride of freedom. Jai Hind!'),
    ),
    FestivalDef(
      id: 'janmashtami',
      category: FestivalCategory.indian,
      priority: 90,
      rule: const ListedDate({2027: (8, 25)}),
      palette: _p(0xFF1A237E, 0xFF3949AB, 0xFFFFD54F),
      text: _t('கிருஷ்ண ஜெயந்தி', 'Krishna Janmashtami', 'இனிய கிருஷ்ண ஜெயந்தி வாழ்த்துகள்!', 'Happy Krishna Janmashtami!',
          'கண்ணனின் அருள் உங்கள் இல்லத்தில் மகிழ்ச்சியை நிறைக்கட்டும்!', 'May Lord Krishna fill your home with happiness!'),
    ),
    FestivalDef(
      id: 'ganesh_chaturthi',
      category: FestivalCategory.indian,
      priority: 95,
      rule: const ListedDate({2027: (9, 4)}),
      palette: _p(0xFFFFE0B2, 0xFFFF8A65, 0xFFB71C1C, light: true),
      text: _t('விநாயகர் சதுர்த்தி', 'Ganesh Chaturthi', 'இனிய விநாயகர் சதுர்த்தி வாழ்த்துகள்!', 'Happy Ganesh Chaturthi!',
          'விநாயகர் அருளால் தடைகள் நீங்கி வெற்றி கிடைக்கட்டும்!', 'May Lord Ganesha remove every obstacle and bring you success!'),
    ),
    FestivalDef(
      id: 'onam',
      category: FestivalCategory.indian,
      region: 'Kerala',
      priority: 90,
      rule: const ListedDate({2027: (9, 12)}),
      palette: _p(0xFFFFFDE7, 0xFFFFF176, 0xFF2E7D32, light: true),
      text: _t('ஓணம்', 'Onam', 'இனிய ஓணம் நல்வாழ்த்துகள்!', 'Happy Onam!',
          'செழிப்பும் ஒற்றுமையும் உங்கள் வாழ்வில் மலரட்டும்!', 'May prosperity and togetherness bloom in your life!'),
    ),
    FestivalDef(
      id: 'navratri',
      category: FestivalCategory.indian,
      priority: 88,
      days: 9,
      rule: const ListedDate({2027: (9, 30)}),
      palette: _p(0xFF880E4F, 0xFFD81B60, 0xFFFFD740),
      text: _t('நவராத்திரி', 'Navratri', 'இனிய நவராத்திரி வாழ்த்துகள்!', 'Happy Navratri!',
          'அன்னையின் அருளால் அறிவும் செல்வமும் வீரமும் பெருகட்டும்!', 'May the Goddess bless you with wisdom, wealth and courage!'),
    ),
    FestivalDef(
      id: 'gandhi_jayanti',
      category: FestivalCategory.indian,
      priority: 95,
      solemn: true,
      rule: const FixedDate(10, 2),
      palette: _p(0xFFF5F0E6, 0xFFE7DCC6, 0xFF6D4C41, light: true),
      text: _t('காந்தி ஜெயந்தி', 'Gandhi Jayanti', 'காந்தி ஜெயந்தி வாழ்த்துகள்!', 'Gandhi Jayanti',
          'அகிம்சையும் உண்மையும் நம் வழிகாட்டியாக இருக்கட்டும்!', 'May truth and non-violence guide our way.'),
    ),
    FestivalDef(
      id: 'dussehra',
      category: FestivalCategory.indian,
      priority: 95,
      rule: const ListedDate({2027: (10, 9)}),
      palette: _p(0xFFBF360C, 0xFFFF6F00, 0xFFFFECB3),
      text: _t('விஜயதசமி', 'Vijayadashami', 'இனிய விஜயதசமி வாழ்த்துகள்!', 'Happy Vijayadashami!',
          'நன்மை என்றும் வெல்லட்டும்; புதிய தொடக்கங்கள் வெற்றி பெறட்டும்!', 'May good always win, and every new beginning succeed!'),
    ),
    FestivalDef(
      id: 'diwali',
      category: FestivalCategory.indian,
      priority: 110,
      rule: const ListedDate({2027: (10, 29)}),
      palette: _p(0xFF3E0A0A, 0xFF8E2400, 0xFFFFC107),
      text: _t('தீபாவளி', 'Diwali', 'இனிய தீபாவளி திருநாள் வாழ்த்துகள்!', 'Happy Diwali!',
          'செல்வமும் நலமும் ஒளியும் உங்கள் இல்லத்தில் நிறையட்டும்!', 'May wealth, wellbeing and light fill your home!'),
    ),

    // ---------------------------------------------------------- Islamic
    FestivalDef(
      id: 'ramadan',
      category: FestivalCategory.islamic,
      priority: 80,
      days: 3,
      rule: const HijriDate(9, 1),
      palette: _p(0xFF0B1E3F, 0xFF0F3D3E, 0xFFE8C468),
      text: _t('ரமலான்', 'Ramadan', 'இனிய ரமலான் நல்வாழ்த்துகள்!', 'Ramadan Mubarak!',
          'அன்பு, அமைதி, மகிழ்ச்சி உங்கள் வாழ்வில் நிறைந்திருக்கட்டும்!', 'May love, peace and happiness fill your life this holy month!'),
    ),
    FestivalDef(
      id: 'eid_al_fitr',
      category: FestivalCategory.islamic,
      priority: 110,
      days: 2,
      rule: const HijriDate(10, 1),
      palette: _p(0xFF0E5B3F, 0xFF1B8A5A, 0xFFF7E7A6),
      text: _t('ஈத் பெருநாள்', 'Eid al-Fitr', 'இனிய ஈத் பெருநாள் நல்வாழ்த்துகள்!', 'Eid Mubarak!',
          'உங்கள் குடும்பத்தில் மகிழ்ச்சியும் அமைதியும் நிலவட்டும்!', 'May happiness and peace stay with you and your family!'),
    ),
    FestivalDef(
      id: 'eid_al_adha',
      category: FestivalCategory.islamic,
      priority: 108,
      rule: const HijriDate(12, 10),
      palette: _p(0xFFF7F2E7, 0xFFE4D5B7, 0xFF1B6E4B, light: true),
      text: _t('பக்ரீத்', 'Eid al-Adha', 'இனிய பக்ரீத் பெருநாள் நல்வாழ்த்துகள்!', 'Eid al-Adha Mubarak!',
          'தியாகமும் அன்பும் உங்கள் வாழ்வில் நிறையட்டும்!', 'May the spirit of sacrifice and love fill your life!'),
    ),
    FestivalDef(
      id: 'muharram',
      category: FestivalCategory.islamic,
      priority: 85,
      solemn: true,
      rule: const HijriDate(1, 1),
      palette: _p(0xFF102027, 0xFF263238, 0xFFB0BEC5),
      text: _t('இஸ்லாமியப் புத்தாண்டு', 'Islamic New Year', 'இஸ்லாமியப் புத்தாண்டு வாழ்த்துகள்!', 'Islamic New Year',
          'புதிய ஆண்டு அமைதியும் நலமும் தரட்டும்!', 'May the new year bring peace and wellbeing.'),
    ),
    FestivalDef(
      id: 'milad_un_nabi',
      category: FestivalCategory.islamic,
      priority: 85,
      rule: const HijriDate(3, 12),
      palette: _p(0xFF004D40, 0xFF00796B, 0xFFFFFFFF),
      text: _t('மீலாது நபி', 'Milad un-Nabi', 'மீலாது நபி வாழ்த்துகள்!', 'Milad un-Nabi Mubarak!',
          'அன்பும் கருணையும் அமைதியும் எங்கும் பரவட்டும்!', 'May love, compassion and peace spread everywhere!'),
    ),

    // -------------------------------------------------------- Christian
    FestivalDef(
      id: 'good_friday',
      category: FestivalCategory.christian,
      priority: 95,
      solemn: true,
      rule: const EasterOffset(-2),
      palette: _p(0xFF2B2338, 0xFF4A3B5C, 0xFFD7CCC8),
      text: _t('புனித வெள்ளி', 'Good Friday', 'புனித வெள்ளி', 'Good Friday',
          'தியாகத்தையும் அன்பையும் நினைவுகூர்வோம்.', 'A day to remember sacrifice and love.'),
    ),
    FestivalDef(
      id: 'easter',
      category: FestivalCategory.christian,
      priority: 95,
      rule: const EasterOffset(0),
      palette: _p(0xFFE1F5FE, 0xFFFFF9C4, 0xFF7E57C2, light: true),
      text: _t('ஈஸ்டர்', 'Easter', 'இனிய ஈஸ்டர் நல்வாழ்த்துகள்!', 'Happy Easter!',
          'புதிய நம்பிக்கையும் மகிழ்ச்சியும் உங்கள் வாழ்வில் மலரட்டும்!', 'May new hope and joy bloom in your life!'),
    ),
    FestivalDef(
      id: 'christmas',
      category: FestivalCategory.christian,
      priority: 110,
      rule: const FixedDate(12, 25),
      palette: _p(0xFF0B3D2E, 0xFF14532D, 0xFFE53935),
      text: _t('கிறிஸ்துமஸ்', 'Christmas', 'இனிய கிறிஸ்துமஸ் நல்வாழ்த்துகள்!', 'Merry Christmas!',
          'அன்பும் அமைதியும் மகிழ்ச்சியும் உங்கள் வாழ்வில் நிறைந்திருக்கட்டும்!', 'Wishing you and your family peace, happiness and joy!'),
    ),
    FestivalDef(
      id: 'new_years_eve',
      category: FestivalCategory.christian,
      priority: 90,
      rule: const FixedDate(12, 31),
      palette: _p(0xFF0D0D2B, 0xFF2D1B69, 0xFFFFD166),
      text: _t('புத்தாண்டு வரவேற்பு', "New Year's Eve", 'புத்தாண்டை வரவேற்போம்!', "Happy New Year's Eve!",
          '{year}-க்கு நன்றி கூறி, {next}-ஐ மகிழ்வுடன் வரவேற்போம்!', 'Thank you, {year}. Here comes {next}!'),
    ),

    // ---------------------------------------------------- International
    FestivalDef(
      id: 'new_year',
      category: FestivalCategory.international,
      priority: 115,
      rule: const FixedDate(1, 1),
      palette: _p(0xFF0B1026, 0xFF3A1C71, 0xFFFFD166),
      text: _t('புத்தாண்டு', 'New Year', 'இனிய புத்தாண்டு {year} நல்வாழ்த்துகள்!', 'Happy New Year {year}!',
          'புதிய ஆண்டில் புதிய வாய்ப்புகளும் வெற்றிகளும் உங்களைத் தேடி வரட்டும்!', 'Wishing you a wonderful year filled with happiness and success!'),
    ),
    FestivalDef(
      id: 'valentines_day',
      category: FestivalCategory.international,
      priority: 60,
      rule: const FixedDate(2, 14),
      palette: _p(0xFFFFE4EC, 0xFFFFB3C7, 0xFFD81B60, light: true),
      text: _t('காதலர் தினம்', "Valentine's Day", 'இனிய காதலர் தின வாழ்த்துகள்!', "Happy Valentine's Day!",
          'அன்பு என்றும் உங்கள் வாழ்வை அழகாக்கட்டும்!', 'May love always make your life beautiful!'),
    ),
    FestivalDef(
      id: 'womens_day',
      category: FestivalCategory.international,
      priority: 60,
      rule: const FixedDate(3, 8),
      palette: _p(0xFF4A148C, 0xFF8E24AA, 0xFFFFC1E3),
      text: _t('மகளிர் தினம்', "International Women's Day", 'இனிய மகளிர் தின வாழ்த்துகள்!', "Happy Women's Day!",
          'பெண்களின் வலிமையையும் சாதனைகளையும் போற்றுவோம்!', 'Celebrating the strength and achievements of women!'),
    ),
  ];
}
