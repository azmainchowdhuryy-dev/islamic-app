import '../../../core/localization/bn_digits.dart';
import '../../../shared/widgets/noori_text.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../shared/widgets/noor_emerald_style.dart';
import '../../quran/screens/short_surahs_screen.dart';
import '../../../shared/widgets/companion.dart';

String readingLabel(BuildContext c, int i) {
  final lang = Localizations.localeOf(c).languageCode;
  const labels = {
    'bn':
        'কুরআন, হাদিস ও দোয়া খুঁজুন|পাঠের ক্যালেন্ডার|গত ৭ দিন|আয়াত|নামাজ|আমল|দৈনিক লক্ষ্য|পড়া চালিয়ে যান|খতম পরিকল্পনা|আজ|অনুবাদ|অ্যাপের ভাষা|কিছু পাওয়া যায়নি',
    'en':
        'Search Quran, Hadith & Dua|Reading calendar|Last 7 days|Verses|Prayers|Deeds|Daily goal|Continue reading|Khatam plan|Today|Translation|App language|No results',
    'id':
        'Cari Al-Qur’an, hadis dan doa|Kalender bacaan|7 hari terakhir|Ayat|Salat|Amal|Target harian|Lanjutkan membaca|Rencana khatam|Hari ini|Terjemahan|Bahasa aplikasi|Tidak ada hasil',
    'ms':
        'Cari al-Quran, hadis dan doa|Kalendar bacaan|7 hari lalu|Ayat|Solat|Amalan|Sasaran harian|Teruskan membaca|Pelan khatam|Hari ini|Terjemahan|Bahasa aplikasi|Tiada hasil',
    'fr':
        'Rechercher dans le Coran, les hadiths et les invocations|Calendrier de lecture|7 derniers jours|Versets|Prières|Bonnes actions|Objectif quotidien|Reprendre la lecture|Lecture complète|Aujourd’hui|Traduction|Langue de l’application|Aucun résultat',
    'tr':
        'Kur’an, hadis ve dua ara|Okuma takvimi|Son 7 gün|Ayet|Namaz|Amel|Günlük hedef|Okumaya devam et|Hatim planı|Bugün|Çeviri|Uygulama dili|Sonuç yok',
    'ar':
        'البحث في القرآن والحديث والدعاء|تقويم القراءة|آخر ٧ أيام|الآيات|الصلوات|الأعمال|الهدف اليومي|متابعة القراءة|خطة الختم|اليوم|الترجمة|لغة التطبيق|لا توجد نتائج',
    'ur':
        'قرآن، حدیث اور دعا تلاش کریں|تلاوت کا کیلنڈر|گزشتہ ۷ دن|آیات|نمازیں|اعمال|روزانہ کا ہدف|تلاوت جاری رکھیں|ختم قرآن کا منصوبہ|آج|ترجمہ|ایپ کی زبان|کوئی نتیجہ نہیں',
    'hi':
        'क़ुरआन, हदीस और दुआ खोजें|पठन कैलेंडर|पिछले 7 दिन|आयतें|नमाज़|अमल|दैनिक लक्ष्य|पढ़ना जारी रखें|ख़त्म की योजना|आज|अनुवाद|ऐप की भाषा|कोई परिणाम नहीं',
  };
  return (labels[lang] ?? labels['en']!).split('|')[i];
}

(int, int, int) readingSummary(SharedPreferences p, DateTime end, int days) {
  int verses = 0, prayers = 0, deeds = 0;
  for (int i = 0; i < days; i++) {
    final date =
        DateTime.utc(
          end.year,
          end.month,
          end.day - i,
        ).toIso8601String().split('T').first;
    Set<String> read(String key) =>
        (p.getStringList('${key}_$date') ?? []).toSet();
    verses +=
        read('quran_confirmed').where((x) => parseAyahSearch(x) != null).length;
    prayers +=
        read(
          'prayer_tracker',
        ).intersection({'fajr', 'dhuhr', 'asr', 'maghrib', 'isha'}).length;
    deeds +=
        read('daily_amal').intersection({
          'quran',
          'morning',
          'evening',
          'charity',
          'parents',
          'istighfar',
        }).length;
  }
  return (verses, prayers, deeds);
}

class ReadingMonth extends StatefulWidget {
  const ReadingMonth(this.p, {super.key});
  final SharedPreferences p;
  @override
  State<ReadingMonth> createState() => _Month();
}

class _Month extends State<ReadingMonth> {
  DateTime day = DateTime.now();
  @override
  Widget build(BuildContext c) {
    final p = widget.p;
    final l = MaterialLocalizations.of(c);
    final now = DateTime.now();
    final start = DateTime(day.year, day.month);
    final offset = (start.weekday - l.firstDayOfWeekIndex) % 7;
    final count = DateTime(day.year, day.month + 1, 0).day;
    final lang = Localizations.localeOf(c).languageCode;
    String digits(Object n) => localizeDigits(n, lang);
    const targets = [1, 3, 5, 10, 15, 20, 30, 50, 100];
    final saved = p.getInt('reading_daily_target');
    final goal = targets.contains(saved) ? saved! : 5;
    final today = readingSummary(p, now, 1).$1;
    final dark = Theme.of(c).brightness == Brightness.dark;
    final accent = dark ? noorGold : noorEmerald;
    Widget panel(Widget child, {bool featured = false}) => Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration:
          dark
              ? noorPanel(selected: featured)
              : BoxDecoration(
                color: Theme.of(c).colorScheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(16),
              ),
      child: child,
    );
    final resume = parseAyahSearch(
      p.getString('noor_quran_last_location') ?? '',
    );
    String label(int i) => readingLabel(c, i);
    Widget summary(String name, DateTime d, int n) {
      final (v, r, a) = readingSummary(p, d, n);
      return panel(
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
          child: Column(
            children: [
              NooriText(
                name,
                style: TextStyle(
                  color: accent,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 7),
              Row(
                children: [
                  for (final item in [(v, 3), (r, 4), (a, 5)])
                    Expanded(
                      child: Column(
                        children: [
                          NooriText(
                            digits(item.$1),
                            style: TextStyle(
                              color: accent,
                              fontSize: 22,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          NooriText(
                            label(item.$2),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      );
    }

    void shift(int n) =>
        setState(() => day = DateTime(day.year, day.month + n));
    return Scaffold(
      backgroundColor: dark ? noorEmerald : null,
      appBar: noorAppBar(title: label(1)),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          if (resume != null)
            panel(
              ListTile(
                trailing: Icon(Icons.arrow_forward, color: accent),
                leading: Icon(Icons.menu_book, color: accent),
                title: NooriText(
                  label(7),
                  style: TextStyle(color: accent, fontWeight: FontWeight.bold),
                ),
                subtitle: NooriText(
                  '${lang == 'bn' ? getBengaliSurahName(resume.$1) : getEnglishSurahName(resume.$1)} · ${digits(resume.$1)}:${digits(resume.$2)}',
                ),
                onTap: () async {
                  await openAyahN(c, resume.$1, resume.$2);
                  if (mounted) setState(() {});
                },
              ),
              featured: true,
            ),
          panel(
            Column(
              children: [
                ListTile(
                  title: NooriText(
                    label(6),
                    style: TextStyle(
                      color: accent,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  subtitle: Text(
                    '${label(9)} · ${digits(today)} / ${digits(goal)} ${label(3)}',
                  ),
                  trailing: DropdownButton<int>(
                    value: goal,
                    items: [
                      for (final n in targets)
                        DropdownMenuItem(value: n, child: Text(digits(n))),
                    ],
                    onChanged: (n) async {
                      if (n != null) await p.setInt('reading_daily_target', n);
                      if (mounted) setState(() {});
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                  child: LinearProgressIndicator(
                    value: (today / goal).clamp(0, 1).toDouble(),
                    color: accent,
                    minHeight: 6,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ],
            ),
          ),
          summary(label(2), now, 7),
          Row(
            children: [
              IconButton(
                onPressed: () => shift(-1),
                icon: const Icon(Icons.chevron_left),
              ),
              Expanded(
                child: Text(
                  l.formatMonthYear(day),
                  textAlign: TextAlign.center,
                ),
              ),
              IconButton(
                onPressed:
                    DateTime(now.year, now.month).isAfter(start)
                        ? () => shift(1)
                        : null,
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
          Row(
            children: [
              for (int i = 0; i < 7; i++)
                Expanded(
                  child: Center(
                    child: Text(
                      l.narrowWeekdays[(i + l.firstDayOfWeekIndex) % 7],
                    ),
                  ),
                ),
            ],
          ),
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 7,
            children: [
              for (int i = 0; i < offset; i++) const SizedBox(),
              for (int i = 1; i <= count; i++)
                Builder(
                  builder: (c) {
                    final d = DateTime(day.year, day.month, i);
                    final n = readingSummary(p, d, 1).$1;
                    return InkWell(
                      onTap:
                          d.isAfter(now) ? null : () => setState(() => day = d),
                      child: Container(
                        margin: const EdgeInsets.all(2),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color:
                              n > 0
                                  ? (dark
                                      ? const Color(0xff19694c)
                                      : noorEmerald)
                                  : null,
                          border:
                              i == day.day
                                  ? Border.all(width: 2, color: accent)
                                  : null,
                        ),
                        child: Text(
                          digits(i),
                          style: TextStyle(color: n > 0 ? noorIvory : null),
                        ),
                      ),
                    );
                  },
                ),
            ],
          ),
          summary(l.formatMediumDate(day), day, 1),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: accent,
              foregroundColor: dark ? noorEmerald : noorIvory,
            ),
            onPressed: () => openN(c, const KhatamScreen()),
            child: Text(label(8)),
          ),
        ],
      ),
    );
  }
}
