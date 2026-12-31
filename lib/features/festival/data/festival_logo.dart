import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/errors/failures.dart';
import '../../../core/widgets/app_logo.dart';
import '../domain/festival.dart';

/// Corner emblem for the in-app logo, per festival artwork.
const _emblems = <String, IconData>{
  'pongal': Icons.wb_sunny_rounded,
  'mattu_pongal': Icons.pets_rounded,
  'kaanum_pongal': Icons.groups_rounded,
  'tamil_new_year': Icons.local_florist_rounded,
  'chithirai': Icons.temple_hindu_rounded,
  'aadi_perukku': Icons.water_rounded,
  'deepavali': Icons.local_fire_department_rounded,
  'karthigai_deepam': Icons.light_mode_rounded,
  'republic_day': Icons.flag_rounded,
  'maha_shivaratri': Icons.nights_stay_rounded,
  'holi': Icons.palette_rounded,
  'ugadi': Icons.spa_rounded,
  'vishu': Icons.filter_vintage_rounded,
  'raksha_bandhan': Icons.volunteer_activism_rounded,
  'independence_day': Icons.flag_rounded,
  'janmashtami': Icons.music_note_rounded,
  'ganesh_chaturthi': Icons.auto_awesome_rounded,
  'onam': Icons.sailing_rounded,
  'navratri': Icons.nightlife_rounded,
  'gandhi_jayanti': Icons.emoji_people_rounded,
  'dussehra': Icons.north_east_rounded,
  'diwali': Icons.auto_awesome_rounded,
  'ramadan': Icons.nightlight_round,
  'eid_al_fitr': Icons.mosque_rounded,
  'eid_al_adha': Icons.mosque_rounded,
  'muharram': Icons.nightlight_round,
  'milad_un_nabi': Icons.star_rounded,
  'good_friday': Icons.church_rounded,
  'easter': Icons.egg_rounded,
  'christmas': Icons.park_rounded,
  'new_years_eve': Icons.schedule_rounded,
  'new_year': Icons.celebration_rounded,
  'valentines_day': Icons.favorite_rounded,
  'womens_day': Icons.female_rounded,
};

/// In-app logo dressing for this festival (null = plain logo). Festivals
/// that have a home-screen icon use that same picture inside the app; the
/// others get a ring and an emblem on the usual logo.
LogoDecoration? logoDecorationFor(FestivalOccurrence? f) {
  if (f == null) return null;
  final launcher = launcherIconFor(f);
  final p = f.palette;
  // The badge needs to stand out from the white logo tile.
  final badge = p.lightBackground ? p.accent : p.bottom;
  return LogoDecoration(
    ring: p.lightBackground ? p.accent : (p.accent.computeLuminance() > 0.25 ? p.accent : p.bottom),
    badge: badge,
    onBadge: badge.computeLuminance() > 0.55 ? const Color(0xFF1B2A41) : Colors.white,
    icon: _emblems[f.def.sceneId] ?? Icons.celebration_rounded,
    asset: launcher == null ? null : 'assets/brand/festival/$launcher.png',
  );
}

/// Home-screen (launcher) icon for a festival: the six icons that ship in
/// the app (tool/make_festival_icons.py). Other festivals keep the usual icon.
const _launcherIcons = <String, String>{
  'pongal': 'pongal',
  'mattu_pongal': 'pongal',
  'kaanum_pongal': 'pongal',
  'tamil_new_year': 'tamil_new_year',
  'deepavali': 'deepavali',
  'diwali': 'deepavali',
  'karthigai_deepam': 'deepavali',
  'ramadan': 'eid',
  'eid_al_fitr': 'eid',
  'eid_al_adha': 'eid',
  'milad_un_nabi': 'eid',
  'christmas': 'christmas',
  'new_year': 'new_year',
  'new_years_eve': 'new_year',
};

/// Launcher icon name for [f], or null for the usual app icon.
String? launcherIconFor(FestivalOccurrence? f) => f == null ? null : _launcherIcons[f.def.sceneId];

/// Switches the Android home-screen icon between the usual one and the
/// festival ones built into the app. Android only; a no-op elsewhere.
///
/// In a release build a festival icon replaces the usual one (MainActivity's
/// own launcher entry is turned off while it shows). In a development build
/// the usual entry is kept as well — two icons show on the home screen —
/// because `flutter run` starts the app through MainActivity.
class LauncherIconService {
  static const _channel = MethodChannel('smart_spend/app_icon');
  static const _prefKey = 'festival_launcher_icon_applied';

  bool get supported => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// Applies [icon] (null = the usual icon) if it isn't already applied.
  /// Returns true when the icon was changed.
  Future<bool> apply(String? icon) async {
    if (!supported) return false;
    try {
      final p = await SharedPreferences.getInstance();
      final applied = p.getString(_prefKey) ?? '';
      if (applied == (icon ?? '')) return false;
      final ok = await _channel.invokeMethod<bool>('set', {'icon': icon}) ?? false;
      // If the phone refused, the native side restored the usual icon.
      await p.setString(_prefKey, ok ? (icon ?? '') : '');
      return ok;
    } catch (e, s) {
      ErrorHandler.log(e, s, 'festival.launcherIcon');
      return false;
    }
  }
}
