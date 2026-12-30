import 'dart:io';
import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_app/core/localization/app_strings.dart';
import 'package:islamic_app/features/home/models/home_city.dart';
import 'package:islamic_app/features/home/services/prayer_calculator.dart';
import 'package:islamic_app/features/ramadan/screens/ramadan_export.dart';
import 'package:islamic_app/features/ramadan/widgets/ramadan_dashboard_widgets.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('64 district draft calendars', () async {
    final f = FontLoader('Kit');
    for (final path in Platform.environment['KIT_FONTS']!.split(':')) {
      f.addFont(File(path).readAsBytes().then((v) => ByteData.sublistView(v)));
    }
    await f.load();
    final dir = Directory('build/ramadan1448')..createSync(recursive: true);
    final start = ramadanStart(DateTime.utc(2027, 1), 0)!;
    final all =
        jsonDecode(File('assets/data/cities_bd.json').readAsStringSync())
            as List;
    expect(all.length, 64);
    final data = <String, Object>{};
    for (final item in all) {
      final city = HomeCity.fromJson(item);
      final rows = <MealRow>[];
      for (int i = 0; i < 30; i++) {
        final date = start.add(Duration(days: i));
        if (ramadanHijri(date, 0).month != 9) break;
        final t = DailyPrayerTimes.calculate(
          latitude: city.lat,
          longitude: city.lng,
          date: date,
          hanafi: true,
          method: PrayerCalculation.karachi,
        );
        expect(t.fajr.isBefore(t.maghrib), true);
        rows.add((date: date, fajr: t.fajr, maghrib: t.maghrib));
      }
      expect(rows.length, anyOf(29, 30));
      data[city.id] = {
        'bn': city.nameBn,
        'en': city.nameEn,
        'rows': [
          for (final r in rows)
            [
              r.date.toIso8601String().substring(0, 10),
              r.fajr.toIso8601String().substring(11, 16),
              r.maghrib.toIso8601String().substring(11, 16),
            ],
        ],
      };
      for (final fmt in RamadanFormat.values) {
        final bytes = await renderRamadan(
          rows: rows,
          place: city.nameBn,
          method: 'Karachi',
          strings: AppStrings('bn'),
          format: fmt,
          year: 1448,
          day: 1,
          source: 'RAMADAN_2027_${city.id}_${fmt.name}',
          draft: true,
          font: 'Kit',
        );
        File(
          '${dir.path}/${city.id}-${fmt.name}.${fmt == RamadanFormat.pdf ? "pdf" : "png"}',
        ).writeAsBytesSync(bytes);
      }
    }
    File('build/ramadan1448.json').writeAsStringSync(jsonEncode(data));
  }, timeout: const Timeout(Duration(minutes: 5)));
}
