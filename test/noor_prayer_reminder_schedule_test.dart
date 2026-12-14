import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_app/core/services/friday_reminders.dart';
import 'package:islamic_app/core/services/prayer_reminder_schedule.dart';
import 'package:islamic_app/core/time/prayer_clock.dart';
import 'package:islamic_app/features/home/models/home_city.dart';
import 'package:islamic_app/features/home/services/prayer_calculator.dart';
import 'package:timezone/timezone.dart' as tz;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('selected cities include Mirzapur, Riyadh and Dubai', () async {
    final countries = await loadPrayerCountries();
    final cities = countries.expand((c) => c.cities);
    final mirzapur = cities.singleWhere((c) => c.id == 'mirzapur_tangail');
    expect(mirzapur.countryCode, 'BD');
    expect(mirzapur.parentDistrictId, 'tangail');
    expect(
      cities.singleWhere((c) => c.id == 'sa_riyadh').timeZone,
      'Asia/Riyadh',
    );
    expect(
      cities.singleWhere((c) => c.id == 'ae_dubai').timeZone,
      'Asia/Dubai',
    );
  });

  const places = [
    (
      name: 'Mirzapur',
      latitude: 24.10287,
      longitude: 90.09841,
      zone: null,
      canonical: 'Asia/Dhaka',
      utcHours: 6,
      method: PrayerCalculation.karachi,
      hanafi: true,
    ),
    (
      name: 'Riyadh',
      latitude: 24.7136,
      longitude: 46.6753,
      zone: 'Asia/Riyadh',
      canonical: 'Asia/Riyadh',
      utcHours: 3,
      method: PrayerCalculation.ummAlQura,
      hanafi: false,
    ),
    (
      name: 'Dubai',
      latitude: 25.2048,
      longitude: 55.2708,
      zone: 'Asia/Dubai',
      canonical: 'Asia/Dubai',
      utcHours: 4,
      method: PrayerCalculation.dubai,
      hanafi: false,
    ),
  ];

  for (final place in places) {
    test(
      '${place.name}: same wall times as Home, no duplicate/past alerts at midnight and Fajr',
      () {
        final zone = prayerZone(place.canonical);
        List<ScheduledPrayerReminder> plan(DateTime now) =>
            planPrayerReminders(
              now: now,
              days: 2,
              latitude: place.latitude,
              longitude: place.longitude,
              hanafi: place.hanafi,
              method: place.method,
              timeZone: place.zone,
            ).toList();

        final beforeMidnight = tz.TZDateTime(zone, 2026, 12, 13, 23, 59, 59);
        final afterMidnight = tz.TZDateTime(zone, 2026, 12, 14, 0, 0, 1);
        final before = plan(beforeMidnight.toUtc());
        final after = plan(afterMidnight.toUtc());
        expect(before.first.dayOffset, 1);
        expect(after.first.dayOffset, 0);
        expect(after.first.prayer, 'fajr');
        expect(after.first.time, before.first.time);
        expect(after.first.time.day, 14);
        expect(
          after.first.time.timeZoneOffset,
          Duration(hours: place.utcHours),
        );
        expect(after.first.time.hour, inInclusiveRange(4, 6));
        expect(after.length, 10);
        expect(
          after.map((r) => r.time.millisecondsSinceEpoch).toSet().length,
          10,
        );
        expect(plan(after.first.time.toUtc()).first.prayer, 'dhuhr');

        final home =
            DailyPrayerTimes.calculate(
              latitude: place.latitude,
              longitude: place.longitude,
              date: prayerDate(afterMidnight),
              hanafi: place.hanafi,
              method: place.method,
              timeZone: place.zone,
            ).entries();
        expect(after.take(5).map((r) => r.prayer), home.map((r) => r.key));
        expect(
          after.take(5).map((r) => r.time.hour * 60 + r.time.minute),
          home.map((r) => r.value.hour * 60 + r.value.minute),
        );
        final fajr = after.first.time;
        expect(
          fajr.toUtc(),
          DateTime.utc(
            2026,
            12,
            14,
            fajr.hour - place.utcHours,
            fajr.minute,
            fajr.second,
          ),
        );
      },
    );

    test('${place.name}: Thursday and Friday reminders use selected zone', () {
      final zone = prayerZone(place.canonical);
      final now = DateTime.utc(2026, 12, 14);
      for (final reminder in FridayReminder.values) {
        final next = reminder.nextAfter(now, zone);
        expect(next.weekday, reminder.weekday);
        expect(next.hour, reminder.hour);
        expect(next.timeZoneOffset, Duration(hours: place.utcHours));
        expect(
          reminder.nextAfter(next, zone).difference(next),
          const Duration(days: 7),
        );
      }
    });
  }
}
