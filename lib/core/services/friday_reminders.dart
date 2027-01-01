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
  thursdayKahf(30011, DateTime.thursday, 20, 0, fridayKahfPayload),
  thursdayDarud(30014, DateTime.thursday, 21, 0, fridayDarudPayload),
  fridayKahf(30012, DateTime.friday, 10, 0, fridayKahfPayload),
  fridayMorningDarud(30015, DateTime.friday, 10, 0, fridayDarudPayload),
  fridayAfternoonKahf(30016, DateTime.friday, 15, 0, fridayKahfPayload),
  fridayDarud(30013, DateTime.friday, 15, 30, fridayDarudPayload);

  const FridayReminder(
    this.id,
    this.weekday,
    this.hour,
    this.minute,
    this.payload,
  );
  final int id, weekday, hour, minute;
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
      minute,
    );
    return candidate.isAfter(now)
        ? candidate
        : tz.TZDateTime(
          zone,
          now.year,
          now.month,
          now.day + days + 7,
          hour,
          minute,
        );
  }

  String title(bool bn) => switch (this) {
    thursdayDarud =>
      bn ? 'জুমার রাতে দরুদ পড়ুন' : 'Thursday evening salawat reminder',
    fridayMorningDarud ||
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
    fridayAfternoonKahf =>
      bn
          ? 'সূরা আল-কাহফ পড়তে চাপুন।'
          : 'Tap to read Surah Al-Kahf this afternoon.',
    thursdayDarud || fridayMorningDarud || fridayDarud =>
      bn
          ? 'নবী ﷺ-এর প্রতি দরুদ পাঠ করুন। দরুদের গাইড খুলতে চাপুন।'
          : 'Send blessings upon the Prophet ﷺ. Tap to open the salawat guide.',
  };
}

(String, String)? fridayCopy(FridayReminder reminder, String lang) {
  final salawat = reminder.payload == fridayDarudPayload;
  final strings = switch (lang) {
    'hi' => (
      'सूरह अल-कहफ़',
      'सूरह अल-कहफ़ पढ़ने के लिए खोलें।',
      'जुमे का दुरूद',
      'नबी ﷺ पर दुरूद भेजें।',
    ),
    'ur' => (
      'سورۃ الکہف',
      'سورۃ الکہف کی تلاوت کے لیے کھولیں۔',
      'جمعہ کا درود',
      'نبی ﷺ پر درود بھیجیں۔',
    ),
    'ar' => (
      'سورة الكهف',
      'اضغط لقراءة سورة الكهف.',
      'الصلاة على النبي',
      'صلّوا على النبي ﷺ.',
    ),
    'id' => (
      'Surah Al-Kahfi',
      'Ketuk untuk membaca Surah Al-Kahfi.',
      'Selawat Jumat',
      'Berselawatlah kepada Nabi ﷺ.',
    ),
    'ms' => (
      'Surah Al-Kahfi',
      'Tekan untuk membaca Surah Al-Kahfi.',
      'Selawat Jumaat',
      'Berselawat ke atas Nabi ﷺ.',
    ),
    'tr' => (
      'Kehf suresi',
      'Kehf suresini okumak için dokunun.',
      'Cuma salavatı',
      'Peygamberimize ﷺ salavat getirin.',
    ),
    'fr' => (
      'Sourate Al-Kahf',
      'Touchez pour lire la sourate Al-Kahf.',
      'Salawat du vendredi',
      'Priez sur le Prophète ﷺ.',
    ),
    _ => null,
  };
  if (strings == null) return null;
  return salawat ? (strings.$3, strings.$4) : (strings.$1, strings.$2);
}

(String, String)? adhkarCopy(String lang, bool morning) => switch (lang) {
  'hi' => (
    morning ? 'सुबह के अज़कार' : 'शाम के अज़कार',
    'अज़कार और दुआएँ पढ़ें।',
  ),
  'ur' => (
    morning ? 'صبح کے اذکار' : 'شام کے اذکار',
    'اذکار اور دعائیں پڑھیں۔',
  ),
  'ar' => (morning ? 'أذكار الصباح' : 'أذكار المساء', 'اقرأ الأذكار والأدعية.'),
  'id' => (morning ? 'Zikir pagi' : 'Zikir petang', 'Baca zikir dan doa.'),
  'ms' => (morning ? 'Zikir pagi' : 'Zikir petang', 'Baca zikir dan doa.'),
  'tr' => (morning ? 'Sabah zikri' : 'Akşam zikri', 'Zikir ve duaları okuyun.'),
  'fr' => (
    morning ? 'Rappels du matin' : 'Rappels du soir',
    'Lisez les invocations.',
  ),
  _ => null,
};
