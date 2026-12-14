import 'package:timezone/timezone.dart' as tz;

import '../../features/home/services/prayer_calculator.dart';
import '../time/prayer_clock.dart';

/// A prayer reminder instant in the clock of the selected location.
/// Android may deliver it later when conserving battery.
typedef ScheduledPrayerReminder =
    ({int dayOffset, int prayerIndex, String prayer, tz.TZDateTime time});

Iterable<ScheduledPrayerReminder> planPrayerReminders({
  required DateTime now,
  required double latitude,
  required double longitude,
  required bool hanafi,
  required PrayerCalculation method,
  required int days,
  String? timeZone,
}) sync* {
  final zone = prayerZone(timeZone ?? 'Asia/Dhaka');
  final localNow = tz.TZDateTime.from(now, zone);
  for (var dayOffset = 0; dayOffset < days; dayOffset++) {
    final date = prayerDate(localNow, dayOffset);
    final entries =
        DailyPrayerTimes.calculate(
          latitude: latitude,
          longitude: longitude,
          date: date,
          hanafi: hanafi,
          method: method,
          timeZone: timeZone,
        ).entries();
    for (var index = 0; index < entries.length; index++) {
      final entry = entries[index];
      final time = entry.value;
      // The calculator's legacy Bangladesh representation is a wall-clock
      // value, not an instant. Interpret it in Dhaka exactly once. With an
      // explicit city zone, the value already represents a real instant.
      final scheduled =
          timeZone == null
              ? tz.TZDateTime(
                zone,
                time.year,
                time.month,
                time.day,
                time.hour,
                time.minute,
                time.second,
              )
              : tz.TZDateTime.from(time, zone);
      if (!scheduled.isAfter(now)) continue;
      yield (
        dayOffset: dayOffset,
        prayerIndex: index,
        prayer: entry.key,
        time: scheduled,
      );
    }
  }
}
