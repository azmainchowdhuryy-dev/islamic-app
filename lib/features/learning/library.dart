import 'dart:async';
import 'package:share_plus/share_plus.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../shared/widgets/noori_text.dart';
import '../../shared/widgets/noor_emerald_style.dart';
import '../../shared/widgets/library_search.dart';
import '../quran/screens/short_surahs_screen.dart';
import '../hadith/screens/hadith_dua_screen.dart';
import '../settings/screens/personal_reminders.dart';
import '../ramadan/screens/ramadan_journal.dart';
import '../worship_guide/guide_content.dart';
import '../worship_guide/guide_languages.dart';
import '../worship_guide/worship_guide_screen.dart';
import 'lessons.dart';
import 'biographies.dart';
import 'dictionary.dart';
part 'study.dart';
part 'practice.dart';
part 'visual.dart';

String _t(BuildContext c, String row) =>
    localLesson(row, Localizations.localeOf(c).languageCode);
Future<void> _push(BuildContext c, Widget page) =>
    Navigator.of(c).push<void>(MaterialPageRoute(builder: (_) => page));
const _resume =
    'আবার পড়ুন|Continue|आगे पढ़ें|جاری رکھیں|متابعة|Lanjutkan|Teruskan|Devam|Reprendre';
const _search = 'অনুসন্ধান|Search|खोजें|تلاش|بحث|Cari|Cari|Ara|Rechercher';
const _quiz = 'কুইজ|Quiz|प्रश्नोत्तरी|کوئز|اختبار|Kuis|Kuiz|Test|Quiz';
const _practice =
    'মুখস্থ করুন|Memorize|याद करें|حفظ کریں|حفظ|Hafalkan|Hafal|Ezberle|Mémoriser';
const _saved =
    'সংরক্ষিত|Saved|सहेजे गए|محفوظ|المحفوظات|Tersimpan|Disimpan|Kaydedilenler|Favoris';
const _steps =
    'ছবিতে নামাজ|Prayer steps|नमाज़ के चरण|نماز کے مراحل|خطوات الصلاة|Langkah salat|Langkah solat|Namaz adımları|Étapes de la prière';
const _units =
    'রাকাতের চার্ট|Prayer units|रकअत तालिका|رکعتوں کی جدول|جدول الركعات|Tabel rakaat|Jadual rakaat|Rekât tablosu|Tableau des unités';
const _days =
    'ইসলামিক ক্যালেন্ডার|Islamic calendar|इस्लामी कैलेंडर|اسلامی کیلنڈر|التقويم الهجري|Kalender Islam|Kalendar Islam|Hicri takvim|Calendrier hégirien';
const _tools =
    'যাকাত হিসাব|Zakat calculator|ज़कात गणना|زکوٰۃ کا حساب|حاسبة الزكاة|Kalkulator zakat|Kalkulator zakat|Zekât hesaplama|Calcul de la zakât';
const _read =
    'আজকের পাঠ|Today’s reading|आज का पाठ|آج کا سبق|قراءة اليوم|Bacaan hari ini|Bacaan hari ini|Günün okuması|Lecture du jour';
const _allDuas =
    'দোয়া ও জিকির|Dua and dhikr|दुआ और ज़िक्र|دعا اور ذکر|الدعاء والذكر|Doa dan zikir|Doa dan zikir|Dua ve zikir|Invocations et rappel';
const _myDuas =
    'আমার দোয়া|My duas|मेरी दुआएँ|میری دعائیں|أدعيتي|Doa saya|Doa saya|Dualarım|Mes invocations';
const _icons = {
  'prayer': Icons.mosque_outlined,
  'purity': Icons.water_drop_outlined,
  'call': Icons.volume_up_outlined,
  'friday': Icons.calendar_today_outlined,
  'dua': Icons.volunteer_activism_outlined,
  'fast': Icons.nights_stay_outlined,
  'zakat': Icons.calculate_outlined,
  'hajj': Icons.explore_outlined,
  'udh': Icons.favorite_border,
  'prophets': Icons.menu_book_outlined,
  'history': Icons.history_edu,
  'family': Icons.home_outlined,
  'names': Icons.abc,
  'start': Icons.auto_stories_outlined,
  'kids': Icons.child_care,
  'funeral': Icons.spa_outlined,
};
Widget _link(
  String text,
  IconData icon,
  VoidCallback tap, {
  String? sub,
  Widget? end,
}) => Card(
  margin: const EdgeInsets.symmetric(vertical: 4),
  elevation: 0,
  shape: RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(16),
    side: const BorderSide(color: Color(0x557B996E)),
  ),
  child: ListTile(
    leading: CircleAvatar(
      radius: 18,
      backgroundColor: const Color(0xff103f33),
      child: Icon(icon, color: noorGold, size: 20),
    ),
    title: NooriText(text, style: const TextStyle(fontWeight: FontWeight.w600)),
    subtitle: sub == null ? null : NooriText(sub),
    trailing: end ?? const Icon(Icons.chevron_right),
    onTap: tap,
  ),
);
Widget _hero(String title, String subtitle, VoidCallback tap) => Material(
  color: const Color(0xff07382b),
  borderRadius: BorderRadius.circular(20),
  clipBehavior: Clip.antiAlias,
  child: InkWell(
    onTap: tap,
    child: Ink(
      decoration: const BoxDecoration(
        image: DecorationImage(
          image: AssetImage('assets/images/noor_emerald_mosque.webp'),
          fit: BoxFit.cover,
          colorFilter: ColorFilter.mode(Color(0x7700261d), BlendMode.srcOver),
        ),
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          NooriText(
            title,
            style: const TextStyle(
              color: noorGold,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          NooriText(
            subtitle,
            style: const TextStyle(
              color: noorIvory,
              fontWeight: FontWeight.bold,
              fontSize: 21,
            ),
          ),
        ],
      ),
    ),
  ),
);

String _fromUrl(String url) {
  final u = Uri.parse(url);
  return u.host == 'quran.com' ? u.pathSegments.join(':') : u.pathSegments.last;
}

String _ref(String r) =>
    _webLinks[r]?.$1 ??
    (r.startsWith('tirmidhi:')
        ? r.replaceFirst('tirmidhi:', 'Jami at-Tirmidhi ')
        : r.startsWith('nasai:')
        ? r.replaceFirst('nasai:', 'Sunan an-Nasai ')
        : r.startsWith('bukhari:')
        ? r.replaceFirst('bukhari:', 'Ṣaḥīḥ al-Bukhārī ')
        : r.startsWith('muslim:')
        ? r.replaceFirst('muslim:', 'Ṣaḥīḥ Muslim ')
        : r.startsWith('abudawud:')
        ? r.replaceFirst('abudawud:', 'Sunan Abi Dawud ')
        : 'Qur’an $r');
bool _verse(String r) => RegExp(r'^\d+:\d+$').hasMatch(r);
Future<void> _openRef(BuildContext c, String r) async {
  if (_verse(r)) {
    final n = r.split(':').map(int.parse).toList();
    return openAyahN(c, n.first, n.last);
  }
  final url =
      _webLinks.containsKey(r)
          ? Uri.parse(_webLinks[r]!.$2)
          : r.contains(':') && int.tryParse(r.split(':').first) != null
          ? Uri.https('quran.com', '/${r.replaceAll(":", "/")}')
          : Uri.https('sunnah.com', '/$r');
  try {
    if (await launchUrl(url, mode: LaunchMode.externalApplication)) return;
  } catch (_) {}
  if (c.mounted) {
    ScaffoldMessenger.of(
      c,
    ).showSnackBar(SnackBar(content: SelectableText('$url')));
  }
}

Widget _source(BuildContext c, Iterable<String> refs) => IconButton(
  tooltip: _t(c, sourcesTitle),
  icon: const Icon(Icons.library_books_outlined),
  onPressed: () => _push(c, _References(refs.toSet().toList())),
);

class _References extends StatelessWidget {
  const _References(this.refs);
  final List<String> refs;
  @override
  Widget build(BuildContext c) => Scaffold(
    appBar: AppBar(title: NooriText(_t(c, sourcesTitle))),
    body: ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: refs.length + 1,
      itemBuilder: (c, i) {
        if (i == 0) {
          return _link(
            _t(
              c,
              'কুরআনের অনুবাদ ও উৎস|Quran translations and credits|क़ुरआन के स्रोत|قرآن کے ماخذ|مصادر القرآن|Sumber Al-Qur’an|Sumber al-Quran|Kur’an kaynakları|Sources du Coran',
            ),
            Icons.menu_book,
            () => _push(c, const QuranSources()),
          );
        }
        final r = refs[i - 1];
        return _link(
          _ref(r),
          _verse(r) ? Icons.menu_book : Icons.open_in_new,
          () => _openRef(c, r),
          sub:
              _webLinks.containsKey(r)
                  ? Uri.parse(_webLinks[r]!.$2).host
                  : _verse(r)
                  ? null
                  : r.contains('-')
                  ? 'Quran.com'
                  : 'Sunnah.com',
        );
      },
    ),
  );
}

class LearningLibrary extends StatefulWidget {
  const LearningLibrary({super.key, this.section});
  final String? section;
  @override
  State<LearningLibrary> createState() => _LibraryState();
}

class _LibraryState extends State<LearningLibrary> {
  String query = '';
  SharedPreferences? prefs;
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    if (mounted) setState(() => prefs = p);
  }

  Future<void> _readLesson(Reading item) async {
    final p = prefs ?? await SharedPreferences.getInstance();
    await p.setString('learn.last', item.id);
    if (!mounted) return;
    await _push(context, _Lesson(item, p));
    if (mounted) {
      setState(() {
        prefs = p;
      });
    }
  }

  @override
  Widget build(BuildContext c) {
    final lang = Localizations.localeOf(c).languageCode;
    final section = widget.section;
    final home = section == null;
    final all = readings.where(
      (x) =>
          home ||
          x.section == section ||
          section == 'saved' && (prefs?.getBool('learn.star.${x.id}') ?? false),
    );
    final filtered = all.where(
      (x) =>
          query.isEmpty ||
          normalizeAyahQuery(
            '${sections[x.section]} ${x.title} ${x.note} ${x.refs} '
            '${biographies[x.id]?.map((e) => "${e.bn} ${e.en}").join(" ") ?? ""}',
          ).contains(query),
    );
    final last =
        all.where((x) => x.id == prefs?.getString('learn.last')).firstOrNull;
    final now = DateTime.now();
    final daily =
        readings[DateTime.utc(
              now.year,
              now.month,
              now.day,
            ).difference(DateTime.utc(2025)).inDays %
            readings.length];
    final title = _t(c, home ? libraryTitle : sections[section] ?? _saved);
    final entries =
        section == 'names'
            ? [...all, ...readings.where((x) => x.section == 'prophets')]
            : all;
    final refs = entries.expand((x) => x.references);
    final guides = WorshipGuide.values.where(
      (g) =>
          home ||
          section ==
              switch (g) {
                WorshipGuide.prayer => 'prayer',
                WorshipGuide.wudu => 'purity',
                _ => 'fast',
              },
    );
    final guideRefs = guides
        .expand((g) => g.entries)
        .expand((e) => e.$5)
        .map((r) => r.$2);

    return Scaffold(
      appBar: AppBar(
        title: NooriText(title, style: const TextStyle(fontSize: 17)),
        actions: [
          _source(c, [
            if (home || section == 'prayer' || section == 'start')
              ..._prayerCredits,
            if (home || section == 'purity') ..._credits('wudu'),
            if (home || section == 'names') 'names:lexicon',
            ...refs,
            ...guideRefs.map(_fromUrl),
            if (home || section == 'prayer' || section == 'start') ..._unitRefs,
          ]),
          if (home)
            IconButton(
              tooltip: _t(c, _saved),
              icon: const Icon(Icons.bookmarks_outlined),
              onPressed:
                  () => _push(c, const LearningLibrary(section: 'saved')),
            ),
        ],
      ),
      body: SafeArea(
        child: _LazyList(
          padding: const EdgeInsets.fromLTRB(14, 8, 14, 32),
          children: [
            TextField(
              onChanged: (s) => setState(() => query = normalizeAyahQuery(s)),
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                hintText: _t(c, _search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(18),
                ),
              ),
            ),
            const SizedBox(height: 10),
            if (home && query.isEmpty) ...[
              _hero(
                _t(c, last == null ? _read : _resume),
                (last ?? daily).label(lang),
                () => _readLesson(last ?? daily),
              ),
              if (last != null)
                _link(
                  _t(c, _read),
                  Icons.today,
                  () => _readLesson(daily),
                  sub: daily.label(lang),
                ),
              for (final e in sections.entries)
                _link(
                  _t(c, e.value),
                  _icons[e.key]!,
                  () async {
                    await _push(c, LearningLibrary(section: e.key));
                    if (mounted) setState(() {});
                  },
                  end: NooriText(
                    '${readings.where((x) => x.section == e.key || e.key == 'names' && x.section == 'prophets').length}  ›',
                  ),
                ),
            ] else ...[
              if (query.isEmpty) ...[
                if (section == 'prayer' || section == 'start') ...[
                  _link(
                    _t(c, _steps),
                    Icons.accessibility_new,
                    () => _push(c, const _Steps()),
                  ),
                  _link(
                    _t(c, _units),
                    Icons.grid_view,
                    () => _push(c, const _Units()),
                  ),
                ],
                for (final g in switch (section) {
                  'prayer' => [WorshipGuide.prayer],
                  'purity' => [WorshipGuide.wudu],
                  'fast' => [
                    WorshipGuide.fastingVirtues,
                    WorshipGuide.fastingBreakers,
                  ],
                  _ => <WorshipGuide>[],
                })
                  _link(
                    guideCopy(lang, g.title(lang == 'bn')),
                    Icons.menu_book,
                    () =>
                        _push(c, WorshipGuideScreen(guide: g, language: lang)),
                  ),
                if (section == 'purity') const _Photo('wudu'),
                if (section == 'fast')
                  _link(
                    _t(c, _days),
                    Icons.calendar_month,
                    () => _push(c, const IslamicDays()),
                  ),
                if (section == 'zakat')
                  _link(
                    _t(c, _tools),
                    Icons.calculate,
                    () => _push(c, ZakatEstimate(lang == 'bn')),
                  ),
                if (section == 'dua') ...[
                  _link(
                    _t(c, _allDuas),
                    Icons.collections_bookmark,
                    () => _push(
                      c,
                      const HadithDuaScreen(section: HadithDuaSection.dua),
                    ),
                  ),
                  _link(
                    _t(c, _myDuas),
                    Icons.favorite_border,
                    () => _push(c, const PersonalDuas()),
                  ),
                ],
                if (section == 'names' && prefs != null)
                  _link(
                    '${_t(c, _lexTitle)} · ${_index.length}',
                    Icons.sort_by_alpha,
                    () => _push(c, _Dictionary(prefs!)),
                  ),
                if (section == 'names')
                  Padding(
                    padding: const EdgeInsets.all(10),
                    child: NooriText(
                      _t(
                        c,
                        'ব্যক্তির নাম ও নাম হিসেবে ব্যবহৃত শব্দ। অর্থগুলো শব্দের, ব্যক্তির পরিচয় নয়।|Personal names and words used as names. Glosses describe the words.|नाम और नामों में प्रयुक्त शब्द|نام اور بطور نام استعمال ہونے والے الفاظ|أسماء وألفاظ تستعمل أسماء|Nama dan kata yang dijadikan nama|Nama dan kata yang digunakan sebagai nama|İsimler ve isim olarak kullanılan kelimeler|Prénoms et mots utilisés comme prénoms',
                      ),
                    ),
                  ),
                if (section == 'hajj') const _Counters(),
                if (section != null &&
                    section != 'saved' &&
                    section != 'names' &&
                    _hasQuiz(all))
                  _link(
                    _t(c, _quiz),
                    Icons.quiz_outlined,
                    () => _push(c, _Quiz(section)),
                  ),
                if (section != 'saved' && section != 'names' && all.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: NooriText(
                      '${_t(c, _learned)} · ${all.where((r) => prefs?.getBool("learn.done.${r.id}") == true).length}/${all.length}',
                    ),
                  ),
              ],
              for (final item
                  in section == 'names'
                      ? (entries
                          .where(
                            (x) => normalizeAyahQuery(x.title).contains(query),
                          )
                          .toList()
                        ..sort(
                          (a, b) => a.label(lang).compareTo(b.label(lang)),
                        ))
                      : filtered)
                _link(
                  item.label(lang),
                  prefs?.getBool('learn.done.${item.id}') == true
                      ? Icons.check_circle
                      : _icons[item.section]!,
                  () => _readLesson(item),
                  sub:
                      section == 'names'
                          ? item.label('ar')
                          : _ref(item.references.first),
                ),
              if (section == 'saved' && all.isEmpty)
                Center(
                  child: NooriText(
                    _t(
                      c,
                      'পাঠের ওপরে বুকমার্ক চাপুন|Use the bookmark on a lesson|पाठ सहेजें|سبق محفوظ کریں|احفظ درسًا|Simpan pelajaran|Simpan pelajaran|Dersi kaydet|Enregistrez une leçon',
                    ),
                  ),
                ),
            ],
            if (home)
              _link(
                _t(
                  c,
                  'কুরআন, হাদিস ও দোয়া খুঁজুন|Search Quran, hadith and duas|क़ुरआन, हदीस और दुआ खोजें|قرآن، حدیث اور دعا تلاش کریں|بحث القرآن والحديث والدعاء|Cari Al-Qur’an, hadis dan doa|Cari al-Quran, hadis dan doa|Kur’an, hadis ve dua ara|Rechercher dans le Coran, les hadiths et les invocations',
                ),
                Icons.manage_search,
                () => _push(c, const LibrarySearch()),
              ),
          ],
        ),
      ),
    );
  }
}

class _Lesson extends StatefulWidget {
  const _Lesson(this.item, this.prefs);
  final Reading item;
  final SharedPreferences prefs;
  @override
  State<_Lesson> createState() => _LessonState();
}

class _LessonState extends State<_Lesson> {
  bool flag(String tag) =>
      widget.prefs.getBool('learn.$tag.${widget.item.id}') ?? false;
  void toggle(String tag) {
    widget.prefs.setBool('learn.$tag.${widget.item.id}', !flag(tag));
    setState(() {});
  }

  @override
  Widget build(BuildContext c) {
    final course =
        readings.where((e) => e.section == widget.item.section).toList();
    final next = course.indexOf(widget.item) + 1;
    final x = widget.item, l = Localizations.localeOf(c).languageCode;
    return Scaffold(
      appBar: AppBar(
        title: NooriText(_t(c, sections[x.section]!)),
        actions: [
          _source(c, x.references),
          IconButton(
            tooltip: MaterialLocalizations.of(c).shareButtonLabel,
            icon: const Icon(Icons.share_outlined),
            onPressed: () {
              final links = x.references.map(
                (r) =>
                    _verse(r)
                        ? 'https://quran.com/${r.replaceAll(":", "/")}'
                        : 'https://sunnah.com/$r',
              );
              SharePlus.instance.share(
                ShareParams(text: 'Noori · ${x.label(l)}\n${links.join("\n")}'),
              );
            },
          ),
          IconButton(
            tooltip: _t(c, _saved),
            icon: Icon(flag('star') ? Icons.bookmark : Icons.bookmark_border),
            onPressed: () => toggle('star'),
          ),
        ],
      ),
      body: SafeArea(
        child: _LazyList(
          padding: const EdgeInsets.all(16),
          children: [
            _hero(
              x.label(l),
              _ref(x.references.first),
              () => _openRef(c, x.references.first),
            ),
            if (biographies[x.id] case final episodes?) ...[
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 14),
                child: NooriText(
                  _t(
                    c,
                    'কুরআনের আলোকে জীবনী · সারসংক্ষেপ|Life in the Quran · Summary|क़ुरआन में जीवन परिचय|قرآنی سیرت|السيرة في القرآن|Kisah dalam Al-Quran|Kisah dalam al-Quran|Kur’an’da hayatı|Récit coranique',
                  ),
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
              ),
              for (final episode in episodes)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (l == 'bn' || l == 'en')
                          NooriText(
                            l == 'bn' ? episode.bn : episode.en,
                            style: const TextStyle(height: 1.65, fontSize: 17),
                          )
                        else ...[
                          _VerseBody(episode.verses.first, l),
                          ExpansionTile(
                            title: const Text('English'),
                            children: [NooriText(episode.en)],
                          ),
                        ],
                        ExpansionTile(
                          tilePadding: EdgeInsets.zero,
                          title: NooriText('Qur’an  ${episode.range}'),
                          children: [
                            for (final ref in episode.verses) ...[
                              _link(
                                _ref(ref),
                                Icons.menu_book,
                                () => _openRef(c, ref),
                              ),
                              _VerseBody(ref, l),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
            ],
            if (x.note.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: NooriText(
                  localLesson(x.note, l),
                  style: const TextStyle(height: 1.6, fontSize: 17),
                ),
              ),
            if (x.ar.isNotEmpty)
              NooriText(
                x.ar,
                style: const TextStyle(fontSize: 25, height: 1.8),
              ),
            if (biographies.containsKey(x.id))
              ExpansionTile(
                title: NooriText(_t(c, _practice)),
                children: [for (final r in x.references) _practiceButton(c, r)],
              )
            else
              for (final r in x.references) ...[
                _link(
                  _ref(r),
                  _verse(r) ? Icons.menu_book : Icons.open_in_new,
                  () => _openRef(c, r),
                  sub:
                      _verse(r)
                          ? null
                          : r.contains('-')
                          ? 'Quran.com'
                          : 'Sunnah.com',
                ),
                if (_verse(r)) _VerseBody(r, l),
                if (_verse(r)) _practiceButton(c, r),
              ],
            CheckboxListTile(
              title: NooriText(
                _t(
                  c,
                  'পড়া শেষ|Completed|पूरा हुआ|مکمل|اكتمل|Selesai|Selesai|Tamamlandı|Terminé',
                ),
              ),
              value: flag('done'),
              onChanged: (_) => toggle('done'),
            ),
            if (next < course.length)
              _link(_t(c, _next), Icons.arrow_forward, () async {
                final item = course[next];
                await widget.prefs.setString('learn.last', item.id);
                if (c.mounted) {
                  Navigator.of(c).pushReplacement(
                    MaterialPageRoute<void>(
                      builder: (_) => _Lesson(item, widget.prefs),
                    ),
                  );
                }
              }, sub: course[next].label(l)),
          ],
        ),
      ),
    );
  }
}

Widget _practiceButton(BuildContext c, String r) => TextButton.icon(
  onPressed: () async {
    final n = r.split(':').map(int.parse).toList();
    try {
      final surah = await loadSurahByNumber(n.first);
      if (c.mounted) {
        await _push(c, HifzScreen(surah, n.last, false));
      }
    } catch (_) {
      if (c.mounted) {
        await _openRef(c, r);
      }
    }
  },
  icon: const Icon(Icons.repeat),
  label: NooriText('${_t(c, _practice)} · $r'),
);

class _VerseBody extends StatefulWidget {
  const _VerseBody(this.ref, this.lang);
  final String ref, lang;
  @override
  State<_VerseBody> createState() => _VerseState();
}

class _VerseState extends State<_VerseBody> {
  late Future<(String, String, String)> verse = readVerse(
    widget.ref,
    widget.lang,
  );
  @override
  void didUpdateWidget(_VerseBody old) {
    super.didUpdateWidget(old);
    if (old.ref != widget.ref || old.lang != widget.lang) {
      verse = readVerse(widget.ref, widget.lang);
    }
  }

  @override
  Widget build(BuildContext c) => FutureBuilder<(String, String, String)>(
    future: verse,
    builder: (c, s) {
      if (s.hasError) {
        return TextButton(
          onPressed:
              () => setState(() => verse = readVerse(widget.ref, widget.lang)),
          child: const Icon(Icons.refresh),
        );
      }
      if (s.connectionState != ConnectionState.done || !s.hasData) {
        return const LinearProgressIndicator();
      }
      final (ar, meaning, note) = s.requireData;
      return Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            NooriText(
              ar,
              textDirection: TextDirection.rtl,
              style: const TextStyle(fontSize: 25, height: 1.9),
            ),
            if (meaning.isNotEmpty)
              NooriText(
                meaning,
                style: const TextStyle(height: 1.6, fontSize: 17),
              ),
            if (note.isNotEmpty) NooriText(note),
            if (translationSources.containsKey(widget.lang))
              NooriText(
                translationCredit(widget.lang),
                style: Theme.of(c).textTheme.bodySmall,
              ),
          ],
        ),
      );
    },
  );
}

// Adjacent verses share one decode, including when widgets mount together.
typedef _Chapter = (ShortSurah, List<(String, String)>?);
final _chapters = <(int, String), Future<_Chapter>>{};
Future<_Chapter> _decodeChapter(int number, String lang) async {
  final chapter = await loadSurahByNumber(number);
  if (lang == 'en') {
    final translated = await loadEnglishTranslationForSurah(chapter);
    if (translated.number != number ||
        translated.verses.length != chapter.verses.length) {
      throw const FormatException('English chapter mismatch');
    }
    return (
      chapter,
      [
        for (final v in translated.verses)
          (v.translationEn!, v.translationNotesEn ?? ''),
      ],
    );
  }
  final extra =
      const {'ar', 'bn'}.contains(lang)
          ? null
          : (await loadExtraMeanings(lang, [number]))[number]!;
  return (chapter, extra);
}

Future<(String, String, String)> readVerse(String ref, String lang) async {
  final n = ref.split(':').map(int.parse).toList();
  final key = (n.first, lang);
  final pending = _chapters.putIfAbsent(
    key,
    () => _decodeChapter(n.first, lang),
  );
  if (_chapters.length > 6) _chapters.remove(_chapters.keys.first);
  late _Chapter loaded;
  try {
    loaded = await pending;
  } catch (_) {
    if (identical(_chapters[key], pending)) _chapters.remove(key);
    rethrow;
  }
  final (chapter, extra) = loaded;
  final v = chapter.verses[n.last - 1];
  if (v.number != n.last || chapter.number != n.first) {
    throw const FormatException('Verse mismatch');
  }
  if (lang == 'ar') {
    return (v.arabic, '', '');
  }
  if (lang == 'bn') {
    return (v.arabic, v.translation, v.translationNotes);
  }

  final tr = extra![n.last - 1];
  return (v.arabic, tr.$1, tr.$2);
}

class _LazyList extends StatelessWidget {
  const _LazyList({required this.children, required this.padding});
  final List<Widget> children;
  final EdgeInsets padding;
  @override
  Widget build(BuildContext context) => ListView.builder(
    padding: padding,
    itemCount: children.length,
    itemBuilder: (_, i) => children[i],
  );
}
