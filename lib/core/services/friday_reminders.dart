import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/timezone.dart' as tz;

const fridayReminderPreference = 'notifications_friday_enabled';
const fridayDarudPayload = 'friday_darud';
const fridayKahfPayload = 'friday_kahf';

bool fridayRemindersEnabled(SharedPreferences prefs) =>
    prefs.getBool(fridayReminderPreference) ??
    ((prefs.getBool('notifications_prayer_enabled') ?? false) ||
        (prefs.getBool('notifications_adhkar_enabled') ?? false));

enum FridayReminder {
  thursdayKahf(30011, DateTime.thursday, 20, fridayKahfPayload),
  fridayKahf(30012, DateTime.friday, 8, fridayKahfPayload),
  fridayDarud(30013, DateTime.friday, 15, fridayDarudPayload);

  const FridayReminder(this.id, this.weekday, this.hour, this.payload);
  final int id, weekday, hour;
  final String payload;

  tz.TZDateTime nextAfter(DateTime instant, tz.Location zone) {
    final now = tz.TZDateTime.from(instant, zone);
    final days = (weekday - now.weekday + 7) % 7;
    final candidate = tz.TZDateTime(
      zone,
      now.year,
      now.month,
      now.day + days,
      hour,
    );
    return candidate.isAfter(now)
        ? candidate
        : tz.TZDateTime(zone, now.year, now.month, now.day + days + 7, hour);
  }

  String title(bool bn) => switch (this) {
    fridayDarud => bn ? 'জুমার দিনে দরুদ পড়ুন' : 'Friday salawat reminder',
    _ => bn ? 'সূরা আল-কাহফ পড়ুন' : 'Read Surah Al-Kahf',
  };

  String body(bool bn) => switch (this) {
    thursdayKahf =>
      bn
          ? 'জুমার রাতের স্মরণ। সূরা আল-কাহফ খুলতে চাপুন।'
          : 'A reminder on Thursday evening. Tap to open Surah Al-Kahf.',
    fridayKahf =>
      bn
          ? 'জুমার সকালের স্মরণ। সূরা আল-কাহফ খুলতে চাপুন।'
          : 'A Friday morning reminder. Tap to open Surah Al-Kahf.',
    fridayDarud =>
      bn
          ? 'নবী ﷺ-এর প্রতি দরুদ পাঠ করুন। দরুদের গাইড খুলতে চাপুন।'
          : 'Send blessings upon the Prophet ﷺ. Tap to open the salawat guide.',
  };
}
