import 'package:hijri_date_time/hijri_date_time.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/timezone.dart' as tz;
import '../../features/home/models/home_city.dart';
import '../../features/home/models/prayer_location_preferences.dart';
import '../../features/home/services/prayer_calculator.dart';
import '../time/prayer_clock.dart';
import '../localization/app_strings.dart';
import 'companion_schedule.dart';

const mealLeads = {
  'wake': [30, 45, 60, 90],
  'end': [5, 10, 15],
  'prep': [15, 30],
  'iftar': [0],
  'night': [0],
  'tara': [0, 15, 30],
};
bool mealEnabled(SharedPreferences p) =>
    p.getBool('odd_nights') == true ||
    p.getBool('shawwal_alert') == true ||
    mealLeads.keys.any((k) => p.containsKey('meal_$k'));
String mealName(String key, String lang) {
  const names = {
    'bn': [
      'সেহরির জন্য উঠুন',
      'সেহরি শেষ',
      'ইফতারের প্রস্তুতি',
      'ইফতার',
      'রাতের শেষ তৃতীয়াংশ',
      'ইশার পর তারাবিহ',
    ],
    'en': [
      'Wake for suhoor',
      'Suhoor ends',
      'Prepare for iftar',
      'Iftar',
      'Final third of night',
      'Tarawih after Isha',
    ],
    'ar': [
      'الاستيقاظ للسحور',
      'نهاية السحور',
      'الاستعداد للإفطار',
      'الإفطار',
      'الثلث الأخير',
      'التراويح بعد العشاء',
    ],
    'hi': [
      'सहरी के लिए उठें',
      'सहरी समाप्त',
      'इफ़्तार की तैयारी',
      'इफ़्तार',
      'रात का आखिरी तिहाई',
      'इशा के बाद तरावीह',
    ],
    'ur': [
      'سحری کے لیے اٹھیں',
      'سحری ختم',
      'افطار کی تیاری',
      'افطار',
      'رات کا آخری تہائی',
      'عشاء کے بعد تراویح',
    ],
    'id': [
      'Bangun sahur',
      'Akhir sahur',
      'Persiapan berbuka',
      'Berbuka',
      'Sepertiga malam terakhir',
      'Tarawih setelah Isya',
    ],
    'ms': [
      'Bangun sahur',
      'Akhir sahur',
      'Bersedia berbuka',
      'Berbuka',
      'Sepertiga akhir malam',
      'Tarawih selepas Isyak',
    ],
    'fr': [
      'Réveil du suhur',
      'Fin du suhur',
      'Préparer l’iftar',
      'Iftar',
      'Dernier tiers de la nuit',
      'Tarawih après Icha',
    ],
    'tr': [
      'Sahura kalk',
      'İmsak',
      'İftara hazırlık',
      'İftar',
      'Gecenin son üçte biri',
      'Yatsıdan sonra teravih',
    ],
  };
  return (names[lang] ?? names['en']!)[mealLeads.keys.toList().indexOf(key)];
}

List<ExtraNotice> mealAlerts(SharedPreferences p, HomeCity city, DateTime now) {
  final out = <ExtraNotice>[];
  if (!mealEnabled(p)) return out;
  final lang = p.getString('lang') ?? 'bn',
      zone = prayerZone(city.timeZone ?? 'Asia/Dhaka');
  final local = tz.TZDateTime.from(now, zone),
      opts = prayerSettingsFor(p, city);
  DailyPrayerTimes times(DateTime date) => DailyPrayerTimes.calculate(
    latitude: city.lat,
    longitude: city.lng,
    date: date,
    hanafi: opts.hanafi,
    method: opts.method,
    timeZone: zone.name,
  );
  for (int i = 0; i <= 30; i++) {
    final date = prayerDate(local, i);
    final h = HijriDateTime.fromGregorian(
      date,
    ).add(Duration(days: (p.getInt('hijri_offset') ?? 0).clamp(-1, 1)));
    final bn = lang == 'bn';
    if (h.month == 10 && h.day > 1 && p.getBool('shawwal_alert') == true) {
      final done = shawwalDays(p, h.year);
      final at = tz.TZDateTime.from(
        times(date).fajr.subtract(const Duration(minutes: 45)),
        zone,
      );
      if (done.length < 6 && !done.contains(h.day) && at.isAfter(now)) {
        out.add((
          time: at,
          title: bn ? 'শাওয়ালের রোজা • সেহরি' : 'Shawwal fast · Suhoor',
          text:
              bn
                  ? '${city.name(lang)} • ফজরের ৪৫ মিনিট আগে। স্থানীয় তারিখ মিলিয়ে নিন।'
                  : '${city.name(lang)} · 45 min before Fajr. Check the local date.',
          payload: 'shawwal',
        ));
      }
    }
    if (h.month != 9) {
      continue;
    }
    final day = times(date), prior = times(prayerDate(date, -1));
    if (h.day >= 21 && h.day.isOdd && p.getBool('odd_nights') == true) {
      // The night of the 21st begins at sunset on the 20th.
      final at = tz.TZDateTime.from(
        prior.maghrib.add(const Duration(minutes: 30)),
        zone,
      );
      if (at.isAfter(now)) {
        out.add((
          time: at,
          title: bn ? 'রমজানের বিজোড় রাত' : 'Odd night of Ramadan',
          text:
              '${city.name(lang)} · ${bn ? "রাত" : "Night"} ${AppStrings(lang).digits(h.day)} · ${bn ? "সূরা আল-কদর ৯৭" : "Quran 97"}',
          payload: 'ramadan',
        ));
      }
    }
    for (final key in mealLeads.keys) {
      final lead = p.getInt('meal_$key');
      if (lead == null || !mealLeads[key]!.contains(lead)) continue;
      final at = switch (key) {
        'tara' => prior.isha.add(Duration(minutes: lead)),
        'night' => DailyPrayerTimes.tahajjudStart(prior.maghrib, day.fajr),
        'wake' || 'end' => day.fajr.subtract(Duration(minutes: lead)),
        _ => day.maghrib.subtract(Duration(minutes: lead)),
      };
      if (!at.isAfter(now)) continue;
      final early = key == 'wake' || key == 'end';
      final target = early ? day.fajr : day.maghrib;
      final label =
          key == 'night' || key == 'tara' || key == 'iftar'
              ? ''
              : " · ${mealName(early ? 'end' : 'iftar', lang)} ${wallTime(target.hour * 60 + target.minute)}";
      out.add((
        time: tz.TZDateTime.from(at, zone),
        title: mealName(key == 'end' ? 'wake' : key, lang),
        text: '${city.name(lang)}$label',
        payload: 'ramadan',
      ));
    }
  }
  return out..sort((a, b) => a.time.compareTo(b.time));
}

Set<int> shawwalDays(SharedPreferences p, int year) =>
    (p.getStringList('shawwal_six_$year') ?? [])
        .map(int.tryParse)
        .whereType<int>()
        .where((n) => n > 1 && n <= 30)
        .toSet();
