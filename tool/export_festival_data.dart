// Generates firebase/functions/src/festival_data.json from the app's own
// festival calendar, so the push-notification function and the app always
// agree on dates and wording.
//
//   flutter test tool/export_festival_data.dart
//
// Re-run after changing lib/features/festival/domain/festival_catalog.dart,
// and once a year to extend the years covered. Without UPDATE the file is
// only checked; it is (re)written when it differs.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:smart_spend_tracker/features/festival/domain/festival_calendar.dart';

const firstYear = 2027;
const yearsCovered = 6;

String _d(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

Map<String, dynamic> buildFestivalData() {
  final cal = FestivalCalendar();
  return {
    'years': [for (var y = firstYear; y < firstYear + yearsCovered; y++) y],
    'festivals': {
      for (final d in cal.defs)
        d.id: {
          'category': d.category.name,
          'priority': d.priority,
          'days': d.days,
          'nameTa': d.text.nameTa,
          'nameEn': d.text.nameEn,
          'greetingTa': d.text.greetTa,
          'greetingEn': d.text.greetEn,
          'wishTa': d.text.wishTa,
          'wishEn': d.text.wishEn,
        },
    },
    // year → festival id → start dates (Hijri dates can fall twice in a year).
    'dates': {
      for (var y = firstYear; y < firstYear + yearsCovered; y++)
        '$y': () {
          final m = <String, List<String>>{};
          for (final o in cal.occurrences(y)) {
            m.putIfAbsent(o.id, () => []).add(_d(o.start));
          }
          return m;
        }(),
    },
  };
}

void main() {
  test('festival data for the notification function is up to date', () {
    final file = File('firebase/functions/src/festival_data.json');
    final json = '${const JsonEncoder.withIndent('  ').convert(buildFestivalData())}\n';
    if (!file.existsSync() || file.readAsStringSync() != json) {
      file.writeAsStringSync(json);
      // ignore: avoid_print
      print('Wrote ${file.path} — redeploy functions to apply.');
    }
    expect(file.readAsStringSync(), json);
  });
}
