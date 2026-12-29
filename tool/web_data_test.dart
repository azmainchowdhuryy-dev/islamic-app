// Export through Flutter so web and mobile use identical prayer calculations.
import 'dart:io';
import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_app/features/home/models/home_city.dart';
import 'package:islamic_app/features/home/services/prayer_calculator.dart';
import 'package:islamic_app/core/time/prayer_clock.dart';
import 'package:islamic_app/features/worship_guide/guide_content.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('export local prayer tables and original guides', () async {
    final cities = <String, dynamic>{};
    final instant = DateTime.now();
    String time(DateTime d) =>
        '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
    for (final country in await loadPrayerCountries()) {
      for (final c in country.cities) {
        final now = prayerClock(instant, c.timeZone);
        final rows = <List<String>>[];
        final method = suggestedPrayerCalculation(country.code);
        final hanafi = suggestedHanafi(country.code);
        for (int n = 0; n < 14; n++) {
          final d = prayerDate(now, n);
          final t = DailyPrayerTimes.calculate(
            latitude: c.lat,
            longitude: c.lng,
            date: d,
            hanafi: hanafi,
            method: method,
            timeZone: c.timeZone,
          );
          rows.add([
            d.toIso8601String().split('T').first,
            ...[t.fajr, t.sunrise, t.dhuhr, t.asr, t.maghrib, t.isha].map(time),
          ]);
        }
        expect(cities.containsKey(c.id), false);
        cities[c.id] = {
          'bn': c.nameBn,
          'en': c.nameEn,
          'country': country.code,
          'zone': c.timeZone ?? 'Asia/Dhaka',
          'method': method.name,
          'hanafi': hanafi,
          'rows': rows,
        };
      }
    }
    final guides = {
      for (final g in WorshipGuide.values)
        g.name: {
          'bn': g.bn,
          'en': g.en,
          'entries': [
            for (final e in g.entries)
              {
                'bn': [e.$1, e.$3],
                'en': [e.$2, e.$4],
                'sources': [
                  for (final r in e.$5) [r.$1, r.$2],
                ],
              },
          ],
        },
    };
    Directory('build').createSync();
    File(
      'build/web_data.json',
    ).writeAsStringSync(jsonEncode({'cities': cities, 'guides': guides}));
  });
}
