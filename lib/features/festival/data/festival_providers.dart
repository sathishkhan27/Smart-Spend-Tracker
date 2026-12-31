import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/timezone.dart' as tz;

import '../../../core/di/providers.dart';
import '../../../core/errors/failures.dart';
import '../domain/festival.dart';
import '../domain/festival_calendar.dart';
import 'festival_logo.dart';

/// Today's calendar date in India (festivals follow Asia/Kolkata, whatever
/// the phone's or the workspace's timezone).
DateTime indiaToday() {
  try {
    final n = tz.TZDateTime.now(tz.getLocation('Asia/Kolkata'));
    return DateTime(n.year, n.month, n.day);
  } catch (_) {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day);
  }
}

/// Current wall-clock time in India.
DateTime indiaNow() {
  try {
    final n = tz.TZDateTime.now(tz.getLocation('Asia/Kolkata'));
    return DateTime(n.year, n.month, n.day, n.hour, n.minute, n.second);
  } catch (_) {
    return DateTime.now();
  }
}

/// What the user chose on this phone.
class FestivalSettings {
  const FestivalSettings({this.enabled = true, this.language = FestivalLanguage.both, this.launcherIcon = true});
  final bool enabled;
  final FestivalLanguage language;

  /// Also change the home-screen icon on major festivals (Android).
  final bool launcherIcon;

  FestivalSettings copyWith({bool? enabled, FestivalLanguage? language, bool? launcherIcon}) =>
      FestivalSettings(enabled: enabled ?? this.enabled, language: language ?? this.language, launcherIcon: launcherIcon ?? this.launcherIcon);
}

/// Loads, caches and refreshes the festival configuration.
///
/// * Cache: the last remote configuration is kept on the phone, read before
///   the first frame ([preload]) so the right splash shows offline too.
/// * Remote: Firestore `app_config/festivals`, fetched at most once every
///   [refreshEvery] (one document read).
/// * Anything missing or broken falls back to the built-in calendar.
abstract final class FestivalStore {
  static const _configKey = 'festival_config_json';
  static const _fetchedKey = 'festival_config_fetched_at';
  static const _enabledKey = 'festival_enabled';
  static const _langKey = 'festival_language';
  static const _iconKey = 'festival_launcher_icon';
  static const refreshEvery = Duration(hours: 12);

  static FestivalConfig cachedConfig = FestivalConfig.empty;
  static FestivalSettings cachedSettings = const FestivalSettings();

  /// Call before runApp.
  static Future<void> preload() async {
    try {
      final p = await SharedPreferences.getInstance();
      cachedSettings = FestivalSettings(
        enabled: p.getBool(_enabledKey) ?? true,
        language: FestivalLanguage.parse(p.getString(_langKey)),
        launcherIcon: p.getBool(_iconKey) ?? true,
      );
      final raw = p.getString(_configKey);
      if (raw != null) cachedConfig = FestivalConfig.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      cachedConfig = FestivalConfig.empty;
    }
  }

  static Future<void> saveSettings(FestivalSettings s) async {
    cachedSettings = s;
    try {
      final p = await SharedPreferences.getInstance();
      await p.setBool(_enabledKey, s.enabled);
      await p.setString(_langKey, s.language.name);
      await p.setBool(_iconKey, s.launcherIcon);
    } catch (e, st) {
      ErrorHandler.log(e, st, 'festival.saveSettings');
    }
  }

  /// Fetches the remote configuration if the cache is older than
  /// [refreshEvery] (or [force]). Returns the new configuration, or null
  /// when nothing was fetched / it failed (the cache stays in use).
  static Future<FestivalConfig?> refresh(FirebaseFirestore db, {bool force = false}) async {
    try {
      final p = await SharedPreferences.getInstance();
      final last = p.getInt(_fetchedKey) ?? 0;
      final now = DateTime.now().millisecondsSinceEpoch;
      if (!force && now - last < refreshEvery.inMilliseconds) return null;
      final snap = await db.collection('app_config').doc('festivals').get().timeout(const Duration(seconds: 12));
      await p.setInt(_fetchedKey, now);
      final data = snap.data();
      // No document = built-in calendar only (and forget an old cache).
      final json = data == null ? null : jsonEncode(_plain(data));
      json == null ? await p.remove(_configKey) : await p.setString(_configKey, json);
      cachedConfig = FestivalConfig.fromJson(json == null ? null : jsonDecode(json) as Map<String, dynamic>);
      return cachedConfig;
    } catch (e, st) {
      ErrorHandler.log(e, st, 'festival.refresh');
      return null;
    }
  }

  /// Firestore values → JSON-safe (timestamps become yyyy-MM-dd).
  static Object? _plain(Object? v) => switch (v) {
        Timestamp t => t.toDate().toIso8601String().substring(0, 10),
        Map m => {for (final e in m.entries) '${e.key}': _plain(e.value)},
        List l => [for (final x in l) _plain(x)],
        _ => v,
      };
}

class FestivalConfigNotifier extends Notifier<FestivalConfig> {
  @override
  FestivalConfig build() => FestivalStore.cachedConfig;

  Future<void> refresh({bool force = false}) async {
    final c = await FestivalStore.refresh(ref.read(firestoreProvider), force: force);
    if (c != null) state = c;
  }
}

class FestivalSettingsNotifier extends Notifier<FestivalSettings> {
  @override
  FestivalSettings build() => FestivalStore.cachedSettings;

  Future<void> save(FestivalSettings s) async {
    state = s;
    await FestivalStore.saveSettings(s);
  }
}

/// Bumped when the app comes back to the foreground, so a festival that
/// started or ended while it was in the background applies without a restart.
class FestivalDayNotifier extends Notifier<DateTime> {
  @override
  DateTime build() => indiaToday();

  void recheck() {
    final d = indiaToday();
    if (d != state) state = d;
  }
}

final festivalConfigProvider = NotifierProvider<FestivalConfigNotifier, FestivalConfig>(FestivalConfigNotifier.new);
final festivalSettingsProvider = NotifierProvider<FestivalSettingsNotifier, FestivalSettings>(FestivalSettingsNotifier.new);
final festivalDayProvider = NotifierProvider<FestivalDayNotifier, DateTime>(FestivalDayNotifier.new);

final festivalCalendarProvider = Provider((ref) => FestivalCalendar(ref.watch(festivalConfigProvider)));

/// Festivals on today (primary first); empty on a normal day or when the
/// user turned festival themes off.
final activeFestivalsProvider = Provider<List<FestivalOccurrence>>((ref) {
  if (!ref.watch(festivalSettingsProvider).enabled) return const [];
  return ref.watch(festivalCalendarProvider).activeOn(ref.watch(festivalDayProvider));
});

final launcherIconServiceProvider = Provider((_) => LauncherIconService());

/// The home-screen icon that should be showing now: a festival icon on a
/// major festival (when allowed by the user and remotely), else null = the
/// usual icon.
final desiredLauncherIconProvider = Provider<String?>((ref) {
  final s = ref.watch(festivalSettingsProvider);
  if (!s.enabled || !s.launcherIcon || !ref.watch(festivalConfigProvider).launcherIcons) return null;
  return launcherIconFor(ref.watch(activeFestivalProvider));
});

/// The one festival that themes the app today, or null.
final activeFestivalProvider = Provider<FestivalOccurrence?>((ref) => ref.watch(activeFestivalsProvider).firstOrNull);
