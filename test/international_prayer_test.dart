import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_app/core/time/prayer_clock.dart';
import 'package:islamic_app/features/home/models/home_city.dart';
import 'package:islamic_app/features/home/models/prayer_location_preferences.dart';
import 'package:islamic_app/features/home/services/prayer_calculator.dart';
import 'package:shared_preferences/shared_preferences.dart';

DailyPrayerTimes calculate(HomeCity city, DateTime day) =>
    DailyPrayerTimes.calculate(
      latitude: city.lat,
      longitude: city.lng,
      date: day,
      hanafi: suggestedHanafi(city.countryCode),
      method: suggestedPrayerCalculation(city.countryCode),
      timeZone: city.timeZone,
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'all countries and major cities have valid dates and ordered prayers',
    () async {
      final countries = await loadPrayerCountries();
      expect(countries.map((country) => country.code).toSet(), {
        'BD',
        'IN',
        'PK',
        'SA',
        'MY',
        'ID',
        'SG',
        'LK',
        'NP',
        'GB',
        'US',
        'EG',
        'SD',
        'CD',
        'CG',
        'JP',
        'CN',
        'CA',
        'AE',
        'QA',
        'OM',
      });
      final ids = <String>{};
      for (final country in countries) {
        for (final city in country.cities) {
          expect(ids.add(city.id), isTrue, reason: city.id);
          for (final day in [
            DateTime.utc(2026, 6, 21),
            DateTime.utc(2026, 12, 21),
          ]) {
            final times = calculate(city, day);
            expect(times.fajr.day, day.day, reason: city.id);
            expect(times.dhuhr.day, day.day, reason: city.id);
            final events = [
              times.fajr,
              times.sunrise,
              times.dhuhr,
              times.asr,
              times.maghrib,
              times.isha,
            ];
            for (var i = 1; i < events.length; i++) {
              expect(
                events[i].isAfter(events[i - 1]),
                isTrue,
                reason:
                    '${city.id} ${events.map((t) => t.toString()).toList()}',
              );
            }
            final nextFajr = calculate(city, prayerDate(day, 1)).fajr;
            expect(nextFajr.isAfter(times.isha), isTrue, reason: city.id);
          }
        }
      }
    },
  );

  test('London handles both DST transitions, Nepal uses +05:45', () async {
    final countries = await loadPrayerCountries();
    final london =
        countries.firstWhere((value) => value.code == 'GB').cities.first;
    for (final transition in [
      (
        before: DateTime.utc(2026, 3, 28),
        after: DateTime.utc(2026, 3, 29),
        first: 0,
        next: 1,
      ),
      (
        before: DateTime.utc(2026, 10, 24),
        after: DateTime.utc(2026, 10, 25),
        first: 1,
        next: 0,
      ),
    ]) {
      final first = calculate(london, transition.before).dhuhr;
      final next = calculate(london, transition.after).dhuhr;
      expect(first.timeZoneOffset, Duration(hours: transition.first));
      expect(next.timeZoneOffset, Duration(hours: transition.next));
      expect(next.difference(first).inMinutes, closeTo(1440, 5));
    }
    expect(prayerClock(DateTime.utc(2026, 1, 2), 'Asia/Kathmandu').minute, 45);
    expect(prayerClock(DateTime.utc(2026, 1, 2), 'America/Los_Angeles').day, 1);
    expect(prayerClock(DateTime.utc(2026, 1, 2), 'Asia/Jayapura').hour, 9);
  });

  test(
    'Singapore calculated start times are near the MUIS reference sample',
    () async {
      // Published MUIS timetable, 1 January 2026:
      // https://www.muis.gov.sg/resources/islamic-calendar/
      final countries = await loadPrayerCountries();
      final city =
          countries.firstWhere((country) => country.code == 'SG').cities.single;
      final times = calculate(city, DateTime.utc(2026, 1, 1));
      final events = [
        times.fajr,
        times.sunrise,
        times.dhuhr,
        times.asr,
        times.maghrib,
        times.isha,
      ];
      const reference = [344, 428, 790, 994, 1151, 1225];
      for (var i = 0; i < events.length; i++) {
        expect(
          events[i].hour * 60 + events[i].minute,
          closeTo(reference[i], 5),
        );
      }
    },
  );

  test(
    'existing Bangladesh method and Asr do not leak into other countries',
    () async {
      SharedPreferences.setMockInitialValues({
        'home_calc_method': 2,
        'home_hanafi': true,
        'home_city': 'tangail',
      });
      final prefs = await SharedPreferences.getInstance();
      final countries = await loadPrayerCountries();
      final bangladesh = countries.first.cities.firstWhere(
        (city) => city.id == 'tangail',
      );
      final makkah =
          countries.firstWhere((value) => value.code == 'SA').cities.first;
      expect(prayerSettingsFor(prefs, bangladesh), (
        method: PrayerCalculation.egyptian,
        hanafi: true,
      ));
      expect(prayerSettingsFor(prefs, makkah), (
        method: PrayerCalculation.ummAlQura,
        hanafi: false,
      ));
      expect(prefs.getString('home_city'), 'tangail');
    },
  );
}
