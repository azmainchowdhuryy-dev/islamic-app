import 'dart:convert';
import 'package:hijri_date_time/hijri_date_time.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/timezone.dart' as tz;
import '../localization/app_strings.dart';
import '../localization/noori_labels.dart';
import '../time/prayer_clock.dart';

String numericInput(String value) {
  final out = StringBuffer();
  for (final code in value.runes) {
    final zero = const [
      0x09e6,
      0x0660,
      0x06f0,
      0x0966,
    ].firstWhere((n) => code >= n && code < n + 10, orElse: () => 0);
    out.writeCharCode(zero == 0 ? code : code - zero + 48);
  }
  return out.toString();
}

// A selected yearly event may be outside the next 30 days. Keep renewing the
// window even when there were no alarms to install during this particular sync.
bool renewCompanionSchedule(SharedPreferences p, String city) =>
    p.getBool('alert_calendar') == true ||
    p.getBool('alert_fasts') == true ||
    (p.getBool('jamaat_alert_${activeMosque(p, city)}') == true &&
        !MosqueTimes.load(p, city).empty) ||
    PersonalPrayer.read(p).any((item) => item.minute != null);

int prayerLead(SharedPreferences p, String key) {
  final lead = p.getInt('alert_lead_$key') ?? p.getInt('alert_lead') ?? 0;
  return const [0, 5, 10, 15, 20, 30].contains(lead) ? lead : 0;
}

String inLang(
  String lang,
  String bn,
  String en,
  String hi,
  String ur,
  String ar,
) => switch (lang) {
  'bn' => bn,
  'hi' => hi,
  'ur' => ur,
  'ar' => ar,
  _ => extraLabel(lang, en),
};
const prayersN = ['fajr', 'dhuhr', 'asr', 'maghrib', 'isha'];
String activeMosque(SharedPreferences p, String city) =>
    p.getBool('jamaat_office_$city') == true ? 'office_$city' : city;
String wallTime(int minute) =>
    '${(minute ~/ 60).toString().padLeft(2, "0")}:${(minute % 60).toString().padLeft(2, "0")}';
String jamaatLabel(String lang) =>
    inLang(lang, 'জামাত', 'Jamaat', 'जमात', 'جماعت', 'الإقامة');
String jumuahLabel(String lang) =>
    inLang(lang, 'জুমা', 'Jumuah', 'जुमुआ', 'جمعہ', 'الجمعة');
String prayerN(String lang, String name) =>
    name == 'friday' ? jumuahLabel(lang) : AppStrings(lang).t(name);

class MosqueTimes {
  final String city;
  final List<int?> daily;
  final List<int> friday;
  const MosqueTimes(this.city, this.daily, this.friday);
  bool get empty => daily.every((v) => v == null) && friday.isEmpty;
  factory MosqueTimes.load(SharedPreferences p, String city) {
    final scope = activeMosque(p, city);
    int? read(String key) {
      final n = p.getInt('jamaat_${scope}_$key');
      return n != null && n >= 0 && n < 1440 ? n : null;
    }

    return MosqueTimes(
      city,
      prayersN.map(read).toList(),
      (p.getStringList('jamaat_friday_$scope') ?? [])
          .map(int.tryParse)
          .whereType<int>()
          .where((n) => n >= 0 && n < 1440)
          .toSet()
          .toList()
        ..sort(),
    );
  }
  Future<void> save(SharedPreferences p) async {
    final scope = activeMosque(p, city);
    for (int i = 0; i < 5; i++) {
      final key = 'jamaat_${scope}_${prayersN[i]}';
      if (daily[i] == null) {
        await p.remove(key);
      } else {
        await p.setInt(key, daily[i]!);
      }
    }
    await p.setStringList(
      'jamaat_friday_$scope',
      friday.map((n) => '$n').toList(),
    );
  }

  String encode(DateTime now) =>
      'NOORI1.' +
      base64Url.encode(
        utf8.encode(
          jsonEncode([city, now.toUtc().millisecondsSinceEpoch, daily, friday]),
        ),
      );
  static MosqueTimes decode(String raw, String city, DateTime now) {
    if (raw.length > 800 || !raw.startsWith('NOORI1.'))
      throw const FormatException('Invalid QR');
    final data = jsonDecode(utf8.decode(base64Url.decode(raw.substring(7))));
    if (data is! List ||
        data.length != 4 ||
        data[0] != city ||
        data[1] is! int ||
        data[2] is! List ||
        data[3] is! List)
      throw const FormatException('Invalid city');
    final age = now.millisecondsSinceEpoch - (data[1] as int);
    if (age < -300000 || age > 7 * 86400000)
      throw const FormatException('Expired');
    final times = data[2] as List, fridays = data[3] as List;
    bool valid(dynamic n) => n is int && n >= 0 && n < 1440;
    if (times.length != 5 ||
        times.any((v) => v != null && !valid(v)) ||
        fridays.length > 6 ||
        !fridays.every(valid))
      throw const FormatException('Invalid times');
    final result = MosqueTimes(
      city,
      times.cast<int?>(),
      fridays.cast<int>().toSet().toList()..sort(),
    );
    if (result.empty) throw const FormatException('Empty times');
    return result;
  }

  List<(int, String)> events(DateTime day) {
    final jumuah = day.weekday == DateTime.friday && friday.isNotEmpty;
    return <(int, String)>[
      for (int i = 0; i < 5; i++)
        if (daily[i] != null && !(jumuah && i == 1)) (daily[i]!, prayersN[i]),
      if (jumuah)
        for (final n in friday) (n, 'friday'),
    ]..sort((a, b) => a.$1.compareTo(b.$1));
  }
}

typedef ExtraNotice =
    ({tz.TZDateTime time, String title, String text, String payload});
String leaveText(String lang, String name, int lead) {
  final n = AppStrings(lang).digits(lead);
  if (lang == 'fr')
    return 'Prière de $name en groupe dans $n min. Partez pour la mosquée.';
  if (lang == 'tr')
    return '$name namazına $n dakika kaldı. Camiye gitme zamanı.';
  if (lang == 'id')
    return 'Jamaah $name dalam $n menit. Saatnya berangkat ke masjid.';
  if (lang == 'ms') return 'Jemaah $name dalam $n minit. Masa untuk ke masjid.';
  return inLang(
    lang,
    '🕌 ${name}${name.endsWith('া') ? 'র' : 'ের'} জামাত $n মিনিট পরে। এখন মসজিদের উদ্দেশ্যে বের হওয়ার সময়।',
    '$name congregation in $n min. Time to leave for the mosque.',
    '$name की जमात $n मिनट में। मस्जिद के लिए निकलें।',
    '$name کی جماعت $n منٹ بعد ہے۔ مسجد کے لیے نکلیں۔',
    'بقي $n دقيقة على إقامة $name. حان وقت الذهاب إلى المسجد.',
  );
}

class PersonalPrayer {
  final String id, body;
  final int? minute;
  const PersonalPrayer(this.id, this.body, this.minute);
  static const key = 'personal_duas_v1';
  String encode() => jsonEncode([id, body, minute]);
  static List<PersonalPrayer> read(SharedPreferences p) {
    final list = <PersonalPrayer>[];
    for (final raw in p.getStringList(key) ?? const <String>[]) {
      try {
        final v = jsonDecode(raw) as List;
        final n = v[2] as int?;
        if (n == null || n >= 0 && n < 1440)
          list.add(PersonalPrayer(v[0] as String, v[1] as String, n));
      } catch (_) {}
    }
    return list;
  }
}

typedef IslamicEvent =
    ({DateTime date, int month, int day, String? title, bool fast});
IslamicEvent islamicEvent(DateTime civil, int adjustment, String lang) {
  final day = prayerDate(civil);
  final h = HijriDateTime.fromGregorian(
    day,
  ).add(Duration(days: adjustment.clamp(-1, 1)));
  final title = switch ((h.month, h.day)) {
    (1, 1) => inLang(
      lang,
      'হিজরি নববর্ষ',
      'Hijri new year',
      'हिजरी नया साल',
      'ہجری نیا سال',
      'رأس السنة الهجرية',
    ),
    (1, 10) => inLang(lang, 'আশুরা', 'Ashura', 'आशूरा', 'عاشوراء', 'عاشوراء'),
    (9, 1) => inLang(
      lang,
      'রমজান শুরু',
      'Ramadan begins',
      'रमज़ान शुरू',
      'رمضان کا آغاز',
      'بداية رمضان',
    ),
    (10, 1) => inLang(
      lang,
      'ঈদুল ফিতর',
      'Eid al-Fitr',
      'ईद उल फ़ित्र',
      'عید الفطر',
      'عيد الفطر',
    ),
    (12, 9) => inLang(
      lang,
      'আরাফার দিন',
      'Day of Arafah',
      'अरफ़ा का दिन',
      'یوم عرفہ',
      'يوم عرفة',
    ),
    (12, 10) => inLang(
      lang,
      'ঈদুল আজহা',
      'Eid al-Adha',
      'ईद उल अज़हा',
      'عید الاضحی',
      'عيد الأضحى',
    ),
    _ => null,
  };
  // Avoid Ramadan, Eid, Tashriq and their uncertain boundaries. Only
  // Monday/Thursday suggestions, subject to local moon sighting.
  final excluded =
      h.month == 9 ||
      h.month == 8 && h.day >= 29 ||
      h.month == 10 && h.day <= 2 ||
      h.month == 12 && h.day >= 9 && h.day <= 14;
  return (
    date: day,
    month: h.month,
    day: h.day,
    title: title,
    fast: !excluded && (day.weekday == 1 || day.weekday == 4),
  );
}

tz.TZDateTime? mosqueInstant(tz.Location zone, DateTime date, int minute) {
  final at = tz.TZDateTime(
    zone,
    date.year,
    date.month,
    date.day,
    minute ~/ 60,
    minute % 60,
  );
  if (at.hour * 60 + at.minute != minute || at.day != date.day) return null;
  return at;
}

List<ExtraNotice> planExtras(
  SharedPreferences p,
  String city,
  tz.Location zone,
  DateTime now, {
  int days = 30,
}) {
  final lang = p.getString('lang') ?? 'bn';
  final local = tz.TZDateTime.from(now, zone);
  final out = <ExtraNotice>[];
  final scope = activeMosque(p, city);
  final walk = (p.getInt('jamaat_walk_$scope') ?? 7).clamp(1, 120);
  final mosque = MosqueTimes.load(p, city);
  final reminders = p.getBool('jamaat_alert_$scope') == true;
  final events = p.getBool('alert_calendar') == true,
      fasts = p.getBool('alert_fasts') == true;
  if (!reminders && !events && !fasts) return out;
  for (int i = 0; i <= days; i++) {
    final date = prayerDate(local, i);
    if (reminders)
      for (final (minute, key) in mosque.events(date)) {
        final at = mosqueInstant(
          zone,
          date,
          minute,
        )?.subtract(Duration(minutes: walk));
        if (at == null || !at.isAfter(now)) continue;
        final name = prayerN(lang, key);
        out.add((
          time: at,
          title: 'Noori · ${jamaatLabel(lang)}',
          text: leaveText(lang, name, walk),
          payload: 'mosque',
        ));
      }
    if (!events && !fasts) continue;
    final event = islamicEvent(date, p.getInt('hijri_offset') ?? 0, lang);
    final time = tz.TZDateTime(zone, date.year, date.month, date.day - 1, 20);
    if (!time.isAfter(now)) continue;
    final notes = [
      if (events && event.title != null) event.title!,
      if (fasts && event.fast)
        inLang(
          lang,
          'ঐচ্ছিক রোজা',
          'Optional fast',
          'नफ़्ल रोज़ा',
          'نفلی روزہ',
          'صيام التطوع',
        ),
    ];
    if (notes.isNotEmpty)
      out.add((
        time: time,
        title:
            'Noori · ${inLang(lang, "আগামীকাল", "Tomorrow", "कल", "کل", "غدًا")}',
        text:
            '${notes.join(" · ")}. ${inLang(lang, "স্থানীয় চাঁদ দেখার ঘোষণা মিলিয়ে নিন।", "Check local moon sighting.", "स्थानीय चाँद की पुष्टि करें।", "مقامی رویتِ ہلال دیکھیں۔", "تحقق من الرؤية المحلية.")}',
        payload: 'islamic_calendar',
      ));
  }
  out.sort((a, b) => a.time.compareTo(b.time));
  return out;
}
