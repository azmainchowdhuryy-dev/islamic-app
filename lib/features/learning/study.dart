part of 'library.dart';

const _lexTitle =
    'নামের অভিধান|Name dictionary|नाम शब्दकोश|ناموں کی لغت|معجم الأسماء|Kamus nama|Kamus nama|İsim sözlüğü|Dictionnaire des prénoms';
const _learned =
    'পড়া শেষ|Completed|पूरा हुआ|مکمل|اكتمل|Selesai|Selesai|Tamamlandı|Terminé';
const _next =
    'পরবর্তী পাঠ|Next lesson|अगला पाठ|اگلا سبق|الدرس التالي|Pelajaran berikut|Pelajaran seterusnya|Sonraki ders|Leçon suivante';
final _index = [
  for (final e in glossary.entries)
    for (final n in e.value.split(' ')) (n, e.key),
]..sort((a, b) => a.$1.compareTo(b.$1));

class _Dictionary extends StatefulWidget {
  const _Dictionary(this.prefs);
  final SharedPreferences prefs;
  @override
  State<_Dictionary> createState() => _DictionaryState();
}

class _DictionaryState extends State<_Dictionary> {
  String query = '';
  bool saved = false;
  bool marked(String n) => widget.prefs.getBool('learn.name.$n') ?? false;
  @override
  Widget build(BuildContext c) {
    final list =
        _index
            .where(
              (e) =>
                  (!saved || marked(e.$1)) &&
                  (query.isEmpty ||
                      normalizeAyahQuery('${e.$1} ${e.$2}').contains(query)),
            )
            .toList();
    return Scaffold(
      appBar: AppBar(
        title: NooriText(_t(c, _lexTitle)),
        actions: [
          _source(c, ['names:lexicon']),
          IconButton(
            tooltip: _t(c, _saved),
            icon: Icon(saved ? Icons.bookmarks : Icons.bookmarks_outlined),
            onPressed: () => setState(() => saved = !saved),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(14),
              child: TextField(
                decoration: InputDecoration(
                  prefixIcon: const Icon(Icons.search),
                  hintText: _t(c, _search),
                  suffixText: '${list.length} / ${_index.length}',
                  border: const OutlineInputBorder(),
                ),
                onChanged: (v) => setState(() => query = normalizeAyahQuery(v)),
              ),
            ),
            Expanded(
              child: ListView.builder(
                key: ValueKey((query, saved)),
                itemCount: list.length + 1,
                itemBuilder: (c, i) {
                  if (i == 0) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      child: NooriText(
                        _t(
                          c,
                          'নামের প্রচলিত বানান ও সম্ভাব্য অর্থ। একই নামের একাধিক বানান আছে। এগুলো কুরআনের দাবি বা ধর্মীয় অনুমোদন নয়।|Reported spellings and possible meanings, including variants. No claim of Quranic origin or religious approval.|प्रचलित वर्तनी और संभावित अर्थ। क़ुरआनी होने या धार्मिक स्वीकृति का दावा नहीं।|رائج املا اور ممکنہ معنی۔ قرآنی نسبت یا دینی توثیق کا دعویٰ نہیں۔|تهجئات متداولة ومعان محتملة، دون ادعاء أصل قرآني أو تزكية شرعية.|Variasi ejaan dan kemungkinan arti, tanpa klaim asal Al-Quran atau pengesahan agama.|Variasi ejaan dan kemungkinan makna, tanpa dakwaan asal al-Quran atau pengesahan agama.|Yazım çeşitleri ve olası anlamlar. Kur’an kökeni veya dinî onay iddiası yoktur.|Variantes et sens possibles, sans attribution coranique ni validation religieuse.',
                        ),
                      ),
                    );
                  }
                  final (n, m) = list[i - 1];
                  return ListTile(
                    title: NooriText(n),
                    subtitle: NooriText(_t(c, m)),
                    trailing: IconButton(
                      tooltip: _t(c, _saved),
                      icon: Icon(
                        marked(n) ? Icons.bookmark : Icons.bookmark_border,
                      ),
                      onPressed: () {
                        widget.prefs.setBool('learn.name.$n', !marked(n));
                        setState(() {});
                      },
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

const _level = 'ধাপ|Level|स्तर|مرحلہ|المستوى|Tingkat|Tahap|Seviye|Niveau';
const _result =
    'ফলাফল|Results|परिणाम|نتیجہ|النتيجة|Hasil|Keputusan|Sonuç|Résultats';
const _best =
    'সেরা ফল|Best|सर्वश्रेष्ठ|بہترین|الأفضل|Terbaik|Terbaik|En iyi|Meilleur';
const _again =
    'আবার চেষ্টা করুন|Retry|फिर प्रयास करें|دوبارہ کوشش|أعد المحاولة|Ulangi|Cuba lagi|Tekrar dene|Réessayer';

class _Quiz extends StatefulWidget {
  const _Quiz(this.topic);
  final String topic;
  @override
  State<_Quiz> createState() => _QuizState();
}

class _QuizState extends State<_Quiz> {
  int level = 0, pos = 0, score = 0;
  int? answer;
  SharedPreferences? prefs;
  late final pool =
      readings
          .where((r) => r.section == widget.topic && r.references.any(_verse))
          .toList();
  // Ask only about verses that distinguish the alternatives in this topic.
  late final questions = [
    for (final x in pool)
      for (final r in x.references)
        if (_verse(r) &&
            pool.where((p) => p.references.contains(r)).length == 1)
          (x, r),
  ];
  int get levels => (questions.length + 4) ~/ 5;
  List<(Reading, String)> get round =>
      questions.skip(5 * level).take(5).toList();
  String get key => 'learn.quiz.${widget.topic}.$level';
  int get best => prefs?.getInt(key) ?? 0;
  late List<Reading> options;
  void prepare() {
    answer = null;
    final right = round[pos].$1;
    final others = pool.where((x) => x != right).toList()..shuffle();
    options = [right, ...others.take(2)]..shuffle();
  }

  @override
  void initState() {
    super.initState();
    prepare();
    SharedPreferences.getInstance().then((p) {
      if (mounted) setState(() => prefs = p);
    });
  }

  void start(int n) => setState(() {
    level = n;
    score = pos = 0;
    prepare();
  });
  @override
  Widget build(BuildContext c) {
    final l = Localizations.localeOf(c).languageCode;
    final done = pos == round.length;
    final q = done ? round.last : round[pos];
    return Scaffold(
      appBar: AppBar(
        title: NooriText(_t(c, _quiz)),
        actions: [_source(c, round.map((r) => r.$2))],
      ),
      body: SafeArea(
        child: ListView(
          key: ValueKey((level, pos)),
          padding: const EdgeInsets.all(16),
          children: [
            if (levels > 1)
              Wrap(
                spacing: 6,
                children: [
                  for (int n = 0; n < levels; n++)
                    ChoiceChip(
                      label: NooriText('${_t(c, _level)} ${n + 1}'),
                      selected: n == level,
                      onSelected: (_) {
                        if (n != level) start(n);
                      },
                    ),
                ],
              ),
            if (done) ...[
              _hero(
                _t(c, _result),
                '$score / ${round.length} · ${_t(c, _best)} $best',
                () => start(level),
              ),
              _link(_t(c, _again), Icons.replay, () => start(level)),
              if (level + 1 < levels)
                _link(
                  '${_t(c, _level)} ${level + 2}',
                  Icons.arrow_forward,
                  () => start(level + 1),
                ),
              for (final (item, ref) in round)
                _link(
                  item.label(l),
                  Icons.menu_book,
                  () => _openRef(c, ref),
                  sub: _ref(ref),
                ),
            ] else ...[
              NooriText('${pos + 1}/${round.length} · ✓ $score'),
              _hero(
                _t(
                  c,
                  'কোন পাঠের আয়াত?|Which reading contains this verse?|किस पाठ की आयत?|کس سبق کی آیت؟|في أي درس هذه الآية؟|Ayat ini dari pelajaran mana?|Ayat ini daripada pelajaran mana?|Bu ayet hangi derste?|Dans quelle leçon figure ce verset ?',
                ),
                _ref(q.$2),
                () => _openRef(c, q.$2),
              ),
              _VerseBody(q.$2, l),
              for (int n = 0; n < options.length; n++)
                _link(
                  options[n].label(l),
                  answer == null
                      ? Icons.circle_outlined
                      : options[n] == q.$1
                      ? Icons.check_circle
                      : n == answer
                      ? Icons.cancel
                      : Icons.circle_outlined,
                  () {
                    if (answer != null) return;
                    setState(() {
                      answer = n;
                      if (options[n] == q.$1) score++;
                    });
                  },
                ),
              if (answer != null)
                FilledButton.icon(
                  icon: const Icon(Icons.arrow_forward),
                  label: NooriText(
                    pos + 1 == round.length
                        ? _t(c, _result)
                        : MaterialLocalizations.of(c).nextPageTooltip,
                  ),
                  onPressed:
                      prefs == null
                          ? null
                          : () => setState(() {
                            pos++;
                            if (pos == round.length) {
                              if (score > best) prefs!.setInt(key, score);
                            } else {
                              prepare();
                            }
                          }),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

bool _hasQuiz(Iterable<Reading> all) {
  final counts = <String, int>{};
  int n = 0;
  for (final x in all) {
    if (!x.references.any(_verse)) continue;
    n++;
    for (final r in x.references.where(_verse)) {
      counts[r] = (counts[r] ?? 0) + 1;
    }
  }
  return n >= 3 && counts.containsValue(1);
}
