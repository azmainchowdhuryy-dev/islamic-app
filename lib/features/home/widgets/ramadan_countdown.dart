import 'package:material_ui/material_ui.dart';
import '../../../core/localization/bn_digits.dart';
import '../../../core/time/prayer_clock.dart';
import '../../../shared/widgets/noori_text.dart';
import '../../ramadan/widgets/ramadan_dashboard_widgets.dart';

typedef CountdownDate = ({int days, int year, DateTime first});

CountdownDate? upcomingRamadan(DateTime local, int offset) {
  final today = prayerDate(local);
  final h = ramadanHijri(today, offset);
  if (h.month != 7 && h.month != 8) return null;
  final first = ramadanStart(today, offset);
  if (first == null) return null;
  final days = first.difference(today).inDays;
  if (days < 1 || days > 45) return null;
  return (days: days, year: h.year, first: first);
}

typedef _Copy =
    ({
      String month,
      String heading,
      String first,
      String calendar,
      String reminder,
      String note,
      String week,
      String weeks,
      String day,
      String days,
    });
const _copy = <String, _Copy>{
  'bn': (
    month: 'রমজান',
    heading: 'রমজান আসতে বাকি',
    first: 'সম্ভাব্য প্রথম রোজা',
    calendar: 'রমজান ক্যালেন্ডার',
    reminder: 'রিমাইন্ডার সেট করুন',
    note: 'চাঁদ দেখার ওপর রমজান শুরুর তারিখ নির্ভর করবে।',
    week: 'সপ্তাহ',
    weeks: 'সপ্তাহ',
    day: 'দিন',
    days: 'দিন',
  ),
  'en': (
    month: 'Ramadan',
    heading: 'Until Ramadan',
    first: 'Expected first fast',
    calendar: 'Ramadan calendar',
    reminder: 'Set reminders',
    note: 'The start date depends on the local moon sighting.',
    week: 'week',
    weeks: 'weeks',
    day: 'day',
    days: 'days',
  ),
  'hi': (
    month: 'रमज़ान',
    heading: 'रमज़ान आने में बाकी',
    first: 'पहले रोज़े की संभावित तारीख',
    calendar: 'रमज़ान कैलेंडर',
    reminder: 'रिमाइंडर लगाएँ',
    note: 'रमज़ान की शुरुआत चाँद दिखने पर निर्भर है।',
    week: 'सप्ताह',
    weeks: 'सप्ताह',
    day: 'दिन',
    days: 'दिन',
  ),
  'ur': (
    month: 'رمضان',
    heading: 'رمضان کی آمد میں باقی',
    first: 'پہلے روزے کی متوقع تاریخ',
    calendar: 'رمضان کیلنڈر',
    reminder: 'یاد دہانی لگائیں',
    note: 'رمضان کا آغاز چاند نظر آنے پر منحصر ہے۔',
    week: 'ہفتہ',
    weeks: 'ہفتے',
    day: 'دن',
    days: 'دن',
  ),
  'ar': (
    month: 'رمضان',
    heading: 'المتبقي على رمضان',
    first: 'أول أيام الصيام المتوقّع',
    calendar: 'تقويم رمضان',
    reminder: 'ضبط التذكيرات',
    note: 'يتحدد بدء رمضان بحسب رؤية الهلال في بلدك.',
    week: 'أسبوع',
    weeks: 'أسابيع',
    day: 'يوم',
    days: 'أيام',
  ),
  'id': (
    month: 'Ramadan',
    heading: 'Menuju Ramadan',
    first: 'Perkiraan awal puasa',
    calendar: 'Kalender Ramadan',
    reminder: 'Atur pengingat',
    note: 'Awal Ramadan mengikuti hasil rukyatulhilal setempat.',
    week: 'minggu',
    weeks: 'minggu',
    day: 'hari',
    days: 'hari',
  ),
  'ms': (
    month: 'Ramadan',
    heading: 'Menjelang Ramadan',
    first: 'Jangkaan hari pertama puasa',
    calendar: 'Kalendar Ramadan',
    reminder: 'Tetapkan peringatan',
    note: 'Tarikh mula Ramadan tertakluk pada cerapan anak bulan.',
    week: 'minggu',
    weeks: 'minggu',
    day: 'hari',
    days: 'hari',
  ),
  'tr': (
    month: 'Ramazan',
    heading: 'Ramazan’a kalan süre',
    first: 'Tahmini ilk oruç günü',
    calendar: 'Ramazan takvimi',
    reminder: 'Hatırlatıcı ayarla',
    note: 'Başlangıç tarihi yerel hilal gözlemine göre değişebilir.',
    week: 'hafta',
    weeks: 'hafta',
    day: 'gün',
    days: 'gün',
  ),
  'fr': (
    month: 'Ramadan',
    heading: 'Avant le ramadan',
    first: 'Premier jour de jeûne prévu',
    calendar: 'Calendrier du ramadan',
    reminder: 'Régler les rappels',
    note: 'La date dépend de l’observation locale du croissant de lune.',
    week: 'semaine',
    weeks: 'semaines',
    day: 'jour',
    days: 'jours',
  ),
};

class RamadanCountdownCard extends StatelessWidget {
  const RamadanCountdownCard({
    super.key,
    required this.date,
    required this.lang,
    required this.city,
    required this.onCalendar,
    required this.onReminders,
    required this.onLocation,
  });
  final CountdownDate date;
  final String lang, city;
  final VoidCallback onCalendar, onReminders, onLocation;
  static const gold = Color(0xffffdc91), ink = Color(0xff063b30);
  @override
  Widget build(BuildContext context) {
    final t = _copy[lang] ?? _copy['en']!;
    final rtl = writingDirection(lang);
    final ar = lang == 'ar';
    String d(int n) => localizeDigits(n, lang);
    String count(int n, bool week) {
      if (ar && n == 2) return week ? 'أسبوعان' : 'يومان';
      if (ar && n == 1) return week ? 'أسبوع واحد' : 'يوم واحد';
      final singular = n == 1 || ar && n > 10;
      return '${d(n)} ${week ? (singular ? t.week : t.weeks) : (singular ? t.day : t.days)}';
    }

    final weeks = date.days ~/ 7, rest = date.days % 7;
    final parts = [
      if (weeks > 0) count(weeks, true),
      if (rest > 0) count(rest, false),
    ];
    final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
    final fullDate = localizeDigits(
      MaterialLocalizations.of(context).formatFullDate(date.first),
      lang,
    );
    Widget action(bool calendar) => FilledButton.icon(
      key: Key(calendar ? 'countdown_calendar' : 'countdown_reminders'),
      onPressed: calendar ? onCalendar : onReminders,
      style: FilledButton.styleFrom(
        backgroundColor: calendar ? gold : const Color(0xff105443),
        foregroundColor: calendar ? ink : gold,
        side: const BorderSide(color: gold),
        minimumSize: const Size(0, 48),
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 11),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
      ),
      icon: Icon(
        calendar ? Icons.calendar_month_outlined : Icons.notifications_outlined,
        size: 19,
      ),
      label: NooriText(
        calendar ? t.calendar : t.reminder,
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
      ),
    );
    return Container(
      margin: const EdgeInsets.fromLTRB(12, 12, 12, 0),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: gold, width: 1.6),
        color: ink,
      ),
      clipBehavior: Clip.antiAlias,
      child: DefaultTextStyle(
        style: const TextStyle(
          color: Colors.white,
          fontFamily: 'Roboto',
          fontSize: 14,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              decoration: const BoxDecoration(
                image: DecorationImage(
                  image: AssetImage('assets/images/noor_emerald_mosque.webp'),
                  fit: BoxFit.cover,
                  alignment: Alignment(.88, 0),
                ),
              ),
              child: DecoratedBox(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Color(0xf0033026),
                      Color(0xc0033026),
                      Color(0x00033026),
                    ],
                    stops: [0, .45, 1],
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 12, 9),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: FractionallySizedBox(
                      widthFactor: .74,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          NooriText(
                            '✦  ${t.month} ${d(date.year)}',
                            textDirection: rtl,
                            style: const TextStyle(
                              color: gold,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 3),
                          NooriText(
                            t.heading,
                            style: const TextStyle(
                              fontSize: 20,
                              height: 1.35,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Wrap(
                            spacing: 10,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text.rich(
                                  TextSpan(
                                    children: [
                                      TextSpan(
                                        text:
                                            ar && date.days <= 2
                                                ? count(date.days, false)
                                                : d(date.days),
                                        style: TextStyle(
                                          fontSize:
                                              ar && date.days <= 2 ? 32 : 46,
                                        ),
                                      ),
                                      if (!(ar && date.days <= 2))
                                        TextSpan(
                                          text:
                                              ' ${ar && date.days > 10 || date.days == 1 ? t.day : t.days}',
                                          style: const TextStyle(fontSize: 20),
                                        ),
                                    ],
                                  ),
                                  textDirection: rtl,
                                  style: const TextStyle(
                                    color: gold,
                                    fontWeight: FontWeight.bold,
                                    height: 1.18,
                                  ),
                                ),
                              ),
                              if (weeks > 0)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 11,
                                    vertical: 4,
                                  ),
                                  margin: const EdgeInsets.only(top: 4),
                                  decoration: BoxDecoration(
                                    color: const Color(0xb6042b22),
                                    borderRadius: BorderRadius.circular(18),
                                    border: Border.all(
                                      color: const Color(0xaae6bf71),
                                    ),
                                  ),
                                  child: NooriText(
                                    parts.join(
                                      ar
                                          ? ' و'
                                          : lang == 'fr'
                                          ? ' et '
                                          : lang == 'bn'
                                          ? ' '
                                          : ' · ',
                                    ),
                                    textDirection: rtl,
                                    style: const TextStyle(
                                      color: gold,
                                      fontSize: 14,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 7, 14, 9),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    children: [
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.event_available_outlined,
                            color: gold,
                          ),
                          const SizedBox(width: 10),
                          Flexible(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                NooriText(
                                  t.first,
                                  style: const TextStyle(
                                    color: Color(0xffcde5d8),
                                  ),
                                ),
                                NooriText(
                                  fullDate,
                                  textDirection: rtl,
                                  style: const TextStyle(
                                    color: gold,
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      InkWell(
                        onTap: onLocation,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const SizedBox(height: 48),
                            const Icon(
                              Icons.place_outlined,
                              color: gold,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Flexible(child: NooriText(city)),
                            const Icon(
                              Icons.expand_more,
                              color: gold,
                              size: 19,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  LayoutBuilder(
                    builder:
                        (context, box) =>
                            box.maxWidth / scale < 325
                                ? Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    action(true),
                                    const SizedBox(height: 8),
                                    action(false),
                                  ],
                                )
                                : Row(
                                  children: [
                                    Expanded(child: action(true)),
                                    const SizedBox(width: 8),
                                    Expanded(child: action(false)),
                                  ],
                                ),
                  ),
                  const SizedBox(height: 6),
                  NooriText(
                    t.note,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: Color(0xffcde5d8),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
