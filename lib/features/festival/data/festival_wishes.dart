import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/di/providers.dart';
import '../../workspace/domain/workspace.dart';
import '../domain/festival.dart';
import '../domain/festival_calendar.dart';
import 'festival_providers.dart';

/// Title and body of a festival wish — the same wording the server pushes
/// (firebase/functions/src/festivals.ts → festivalMessage).
({String title, String body}) festivalWishMessage(FestivalOccurrence f, FestivalLanguage l) => switch (l) {
      FestivalLanguage.english => (title: f.fill(f.text.greetEn), body: f.fill(f.text.wishEn)),
      FestivalLanguage.tamil => (title: f.fill(f.text.greetTa), body: f.fill(f.text.wishTa)),
      FestivalLanguage.both => (title: f.fill(f.text.greetTa), body: '${f.fill(f.text.wishTa)}\n${f.fill(f.text.greetEn)}'),
    };

String festivalTopicLanguage(FestivalLanguage l) => switch (l) {
      FestivalLanguage.english => 'en',
      FestivalLanguage.tamil => 'ta',
      FestivalLanguage.both => 'both',
    };

/// The next wish to schedule on the phone: the most important festival of
/// the next festival start day whose send time ([hour]:00 India time) is
/// still ahead of [now] (India wall-clock).
FestivalOccurrence? nextFestivalWish(FestivalCalendar cal, DateTime now, {int? hour}) {
  final h = hour ?? cal.config.notificationHour;
  final upcoming = cal.upcoming(now, limit: 40).where((o) => o.notify && DateTime(o.start.year, o.start.month, o.start.day, h).isAfter(now)).toList();
  if (upcoming.isEmpty) return null;
  final day = upcoming.first.start;
  final sameDay = upcoming.where((o) => o.start == day).toList()
    ..sort((a, b) {
      final p = b.priority.compareTo(a.priority);
      if (p != 0) return p;
      final len = a.days.compareTo(b.days);
      return len != 0 ? len : a.id.compareTo(b.id);
    });
  return sameDay.first;
}

/// Keeps festival wishes in step with the user's choices: the push topic
/// for their language (or none when wishes are off) and the local fallback
/// for the next festival. Safe to call often.
final festivalWishSyncProvider = Provider<Future<void> Function()>((ref) => () async {
      final profile = ref.read(profileProvider).value;
      if (profile == null) return;
      final on = profile.notificationPrefs[NotificationPrefKeys.festivalWishes] ?? true;
      final lang = ref.read(festivalSettingsProvider).language;
      final service = ref.read(notificationServiceProvider);
      await service.syncFestivalTopic(on ? festivalTopicLanguage(lang) : null);
      final cal = ref.read(festivalCalendarProvider);
      final nowIndia = indiaNow();
      final next = on && cal.config.enabled ? nextFestivalWish(cal, nowIndia) : null;
      if (next == null) return service.scheduleFestivalWish(null);
      final msg = festivalWishMessage(next, lang);
      await service.scheduleFestivalWish((
        // A few minutes after the server's send time: the push normally
        // arrives first and this simply replaces it.
        at: DateTime(next.start.year, next.start.month, next.start.day, cal.config.notificationHour, 5),
        title: msg.title,
        body: msg.body,
        tag: 'festival_${next.key}',
      ));
    });
