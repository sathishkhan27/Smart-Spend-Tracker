# Festival themes, greetings and wishes

On a festival day the app shows that festival's own splash greeting and
dashboard header, in Tamil, English or both, and a festival wish is pushed to
the phone. On every other day nothing is shown and the app looks exactly as
it always does.

## What the user sees

| Where | Festival day | Normal day |
|---|---|---|
| App launch | Full-screen greeting with the festival's artwork for ~3 s (tap to skip), once per launch | Usual splash |
| Home | Festival header card under the top bar (tap = full greeting) | Nothing (zero height) |
| Notification | One wish at 08:00 IST on the festival's first day | Nothing |
| Profile → Festival themes | On/off, greeting language, what's coming, preview of every design | Same |

A festival that starts or ends while the app is in the background applies
when the app is opened again — no restart needed.

## Architecture (`lib/features/festival/`)

| File | Role |
|---|---|
| `domain/festival.dart` | Model: `FestivalDef`, `FestivalOccurrence`, date rules, palette, wording, language |
| `domain/festival_catalog.dart` | The 34 built-in festivals: date rule, Tamil + English wording, colours, priority |
| `domain/festival_calendar.dart` | `FestivalCalendar` (which festival is on, priority, upcoming), `FestivalConfig` (remote overrides), Easter and Hijri maths |
| `data/festival_providers.dart` | `FestivalStore` (cache + remote fetch + user settings), Riverpod providers, India "today" |
| `data/festival_wishes.dart` | Push topic + local fallback for the next wish |
| `presentation/art_kit.dart` | Drawing toolkit (flames, lamps, kolam, moon, lanterns, fireworks…) |
| `presentation/scenes_a.dart`, `scenes_b.dart` | One illustration function per festival |
| `presentation/festival_artwork.dart` | Scene registry, animated painter, remote-image fallback |
| `presentation/festival_splash.dart` | `FestivalSplashView`, `FestivalSplashGate` (launch overlay, resume re-check, config refresh) |
| `presentation/festival_header.dart` | `FestivalHeader` / `FestivalHeaderCard` for the dashboard |
| `presentation/festival_settings_screen.dart` | Settings and design preview |

Integration points (small, additive):
`main.dart` (preload cache), `app.dart` (`FestivalSplashGate` around the app),
`dashboard_screen.dart` (one sliver under the header), router + Profile menu
(settings screen), notification service / kinds / preference key.

Server: `firebase/functions/src/festivals.ts` (pure logic),
`festivalWishes` in `index.ts`, `festival_data.json` (generated).

## Dates

| Kind | Festivals | How |
|---|---|---|
| Fixed | New Year, Pongal (+ Mattu, Kaanum), Republic Day, Valentine's, Women's Day, Tamil New Year, Vishu, Aadi Perukku, Independence Day, Gandhi Jayanti, Christmas, New Year's Eve | Computed for any year (Pongal / Vishu have per-year exceptions) |
| Easter-based | Good Friday, Easter | Computed for any year |
| Islamic | Ramadan, Eid al-Fitr, Eid al-Adha, Islamic New Year, Milad un-Nabi | Tabular Hijri calendar for any year; **can be a day off the moon sighting** — correct remotely |
| Lunisolar | Deepavali, Diwali, Karthigai Deepam, Chithirai, Holi, Maha Shivaratri, Ugadi, Raksha Bandhan, Janmashtami, Ganesh Chaturthi, Onam, Navratri, Vijayadashami | Per-year list. The bundled seed has **2027 only and is provisional**. Add each year's official dates remotely |

Provisional dates are flagged "date to be confirmed" in Profile → Festival
themes. **Before each festival season, confirm the official dates and put
them in the remote configuration.** A lunisolar festival with no date for a
year is simply not shown.

All festival days are calendar days in **Asia/Kolkata**, whatever the phone's
timezone.

## Remote configuration (no app release needed)

Firestore document **`app_config/festivals`** (edit in the Firebase console;
readable by signed-in users, not writable from the app). Every field is
optional. The app fetches it at most once every 12 hours, caches it on the
phone and uses the cache offline; anything missing or malformed falls back to
the built-in calendar.

```json
{
  "enabled": true,
  "notificationsEnabled": true,
  "notificationHour": 8,
  "islamicOffsetDays": 0,
  "festivals": {
    "eid_al_fitr": {
      "dates": { "2027": { "start": "2027-03-11", "end": "2027-03-12" } }
    },
    "deepavali": {
      "dates": { "2028": "2028-10-17" },
      "yearly": {
        "2028": {
          "greetingTa": "இனிய தீபாவளி 2028 நல்வாழ்த்துகள்!",
          "greetingEn": "Happy Deepavali 2028!",
          "colors": ["#2A0845", "#6441A5", "#FFB300"],
          "splashImageUrl": "https://…/deepavali_2028_splash.webp",
          "headerImageUrl": "https://…/deepavali_2028_header.webp"
        }
      }
    },
    "valentines_day": { "enabled": false },
    "vishu": { "priority": 130 },
    "christmas": { "notify": false }
  },
  "custom": [
    {
      "id": "founders_day", "scene": "new_year", "category": "international",
      "nameTa": "நிறுவனர் தினம்", "nameEn": "Founders Day",
      "greetingTa": "நிறுவனர் தின வாழ்த்துகள்!", "greetingEn": "Happy Founders Day!",
      "wishTa": "…", "wishEn": "…", "priority": 60,
      "dates": { "2027": "2027-06-01" }
    }
  ]
}
```

Per-festival keys: `enabled`, `notify`, `priority`, `days`, `offsetDays`
(Islamic), `dates` (`{"<year>": "yyyy-MM-dd"}` or `{start, end}`), `nameTa`,
`nameEn`, `greetingTa`, `greetingEn`, `wishTa`, `wishEn`, `colors`
(`[top, bottom, accent]`), `splashImageUrl`, `headerImageUrl`,
`notificationImageUrl`, and `yearly` (the same keys for one year only).
`{year}` and `{next}` in any wording become the festival's year and the year
after.

Artwork: the built-in illustrations are drawn in code (no downloads, sharp on
every screen). A remote image URL replaces the illustration for that
festival / year; if it fails to load the illustration stays. Brand-new
illustration *styles* need an app release; a `custom` festival reuses a
built-in one through `scene`.

Overlaps: the highest `priority` is the theme of the day; on a tie the
shorter festival wins (a one-day festival inside a long season). Other
festivals of the day are named under the greeting.

## Wishes (push notifications)

* **Server (primary):** `festivalWishes` runs hourly; at `notificationHour`
  (India time) on a festival's first day it sends to the FCM topics
  `festival_wishes_ta`, `festival_wishes_en`, `festival_wishes_both`.
  `festival_notifications/{festivalId_year}` is created first — the
  duplicate guard and the delivery history.
* **Phone:** subscribes to the topic for the chosen language when
  Notification preferences → *Festival wishes* is on, and unsubscribes when
  off. It also schedules the next wish locally (Android) as a fallback; push
  and fallback share one notification slot, so only one is shown.
* Tapping a wish opens the app on Home.

## App logo

* **Inside the app** (home header, splash, lock screen, wordmark): on a
  festival day every `AppLogo` gains a ring in the festival's colour and a
  small emblem in the corner (`data/festival_logo.dart`, set through
  `AppLogo.decoration`). The logo itself is always shown in full. On a normal
  day the decoration is null and the logo is drawn exactly as usual. Works
  for all festivals, including remote `custom` ones. Festivals that have a
  home-screen icon (below) show that very same picture inside the app
  instead (`assets/brand/festival/<name>.png`, written by the same script),
  so the logo in the app and on the home screen match.
* **Home-screen icon (Android):** six icons ship in the app — Pongal, Tamil
  New Year, Deepavali, Eid, Christmas, New Year — each the app logo on a
  festive background with an emblem (`tool/make_festival_icons.py`). They are
  `<activity-alias>` entries, off by default; `MainActivity` keeps its usual
  launcher entry, so a normal day is unchanged. On a major festival the app
  switches while it is in the background and switches back afterwards
  (`AppIcon` in `MainActivity.kt`). Related festivals share an icon (Mattu /
  Kaanum Pongal → Pongal; Diwali, Karthigai Deepam → Deepavali; Ramadan, both
  Eids, Milad → Eid; New Year's Eve → New Year); all others keep the usual icon.
  * Off switch: Profile → Festival themes → *Festive home-screen icon*, or
    remotely with `"launcherIcons": false`.
  * Verified on a phone (Android 11): with the festival icon on, the app
    opens from it and from the launcher intent.
  * Development builds keep the usual icon as well while a festival icon is
    on (two icons show), because `flutter run` starts the app through
    `MainActivity`. Release builds show only the festival icon.
  * Limits: new icons need an app release; some launchers move or remove the
    home-screen shortcut when the icon changes; not on iOS.

## Deploying

```bash
flutter test tool/export_festival_data.dart   # regenerate server data after changing the catalog
firebase deploy --only firestore:rules,functions
```

`firestore:rules` adds read access to `app_config`. Without the deploy the
app still works on the built-in calendar and local wishes; only remote
corrections and server pushes are missing.

## Adding a festival with its own design

1. Add a `FestivalDef` to `festival_catalog.dart` (date rule, wording, palette, priority).
2. Write its scene in `scenes_a.dart` / `scenes_b.dart` and register it in `festivalScenes`.
3. `flutter test tool/export_festival_data.dart`, then redeploy functions.

## Tests

`test/festival_calendar_test.dart` (dates, priority, remote overrides, year
transition), `test/festival_ui_test.dart` (splash gate, header, every scene
in both layouts, wishes, offline cache), `firebase/functions/src/test/festivals.test.ts`.
