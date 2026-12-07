import 'package:timezone/data/latest_all.dart' as zones;
import 'package:timezone/timezone.dart' as tz;

import 'bangladesh_clock.dart';

bool _initialized = false;
void ensurePrayerZones() {
  if (_initialized) return;
  zones.initializeTimeZones();
  _initialized = true;
}

tz.Location prayerZone(String name) {
  ensurePrayerZones();
  return tz.getLocation(name);
}

// Bangladesh retains the existing shifted-UTC representation for its callers.
// International calculations and comparisons use real zoned instants.
DateTime prayerClock(DateTime instant, String? zone) =>
    zone == null
        ? bangladeshWallClock(instant)
        : tz.TZDateTime.from(instant, prayerZone(zone));

DateTime prayerDate(DateTime date, [int dayOffset = 0]) =>
    DateTime.utc(date.year, date.month, date.day + dayOffset);
