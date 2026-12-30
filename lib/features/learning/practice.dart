part of 'library.dart';

const _stepData = [
  (
    'নিয়ত ও কিবলা|Intention and qibla|नीयत और क़िबला|نیت اور قبلہ|النية والقبلة|Niat dan kiblat|Niat dan kiblat|Niyet ve kıble|Intention et qibla',
    0,
    '2:144 bukhari:1',
  ),
  (
    'দাঁড়িয়ে তাকবির|Opening takbir|तकबीर|تکبیر|تكبيرة الإحرام|Takbir pembuka|Takbiratul ihram|İftitah tekbiri|Takbir initial',
    1,
    'bukhari:735 bukhari:757',
  ),
  (
    'সূরা ফাতিহা পড়ুন|Recite Al-Fatiha|फ़ातिहा पढ़ें|فاتحہ پڑھیں|قراءة الفاتحة|Baca Al-Fatihah|Baca al-Fatihah|Fâtiha okuyun|Réciter Al-Fatiha',
    2,
    '1:1 bukhari:756',
  ),
  (
    'রুকুতে স্থির হোন|Pause in bowing|रुकू में ठहरें|رکوع میں ٹھہریں|الطمأنينة في الركوع|Tenang saat rukuk|Tenang ketika rukuk|Rükûda bekleyin|Marquer une pause en inclinaison',
    3,
    'bukhari:757',
  ),
  (
    'সোজা হয়ে দাঁড়ান|Stand upright|सीधे खड़े हों|سیدھے کھڑے ہوں|الاعتدال قائمًا|Berdiri tegak|Berdiri tegak|Doğrulun|Se redresser',
    0,
    'bukhari:757',
  ),
  (
    'প্রথম সিজদায় স্থির হোন|Pause in the first prostration|पहला सजदा|پہلا سجدہ|السجدة الأولى|Sujud pertama|Sujud pertama|İlk secde|Première prosternation',
    4,
    'bukhari:793',
  ),
  (
    'দুই সিজদার মাঝে বসুন|Sit between prostrations|दो सजदों के बीच बैठें|دو سجدوں کے درمیان بیٹھیں|الجلسة بين السجدتين|Duduk antara dua sujud|Duduk antara dua sujud|İki secde arası oturuş|Assise entre les prosternations',
    5,
    'bukhari:793',
  ),
  (
    'দ্বিতীয় সিজদা|Second prostration|दूसरा सजदा|دوسرا سجدہ|السجدة الثانية|Sujud kedua|Sujud kedua|İkinci secde|Seconde prosternation',
    4,
    'bukhari:793',
  ),
  (
    'শেষ বৈঠকে তাশাহহুদ ও দরুদ|Final sitting and blessings|अंतिम बैठक और दरूद|آخری قعدہ اور درود|التشهد الأخير والصلاة على النبي|Tahiyat akhir dan selawat|Tahiyat akhir dan selawat|Son oturuş ve salavat|Dernière assise et salutations',
    5,
    'bukhari:831 bukhari:6357',
  ),
  (
    'সালাম|Taslim|सलाम|سلام|التسليم|Salam|Salam|Selam|Salutations finales',
    5,
    'bukhari:838',
  ),
];
final _stepRefs = _stepData.expand((s) => s.$3.split(' ')).toSet();
const _prayers = [
  'ফজর|Fajr|फ़ज्र|فجر|الفجر|Subuh|Subuh|Sabah|Fajr',
  'যোহর|Dhuhr|ज़ुहर|ظہر|الظهر|Zuhur|Zohor|Öğle|Dhuhr',
  'আসর|Asr|अस्र|عصر|العصر|Asar|Asar|İkindi|Asr',
  'মাগরিব|Maghrib|मग़रिब|مغرب|المغرب|Magrib|Maghrib|Akşam|Maghrib',
  'ইশা|Isha|इशा|عشاء|العشاء|Isya|Isyak|Yatsı|Icha',
];
final _unitRefs = {
  '4:103',
  'bukhari:543',
  'bukhari:1090',
  'bukhari:1091',
  ..._stepRefs,
};
const dailyUnits = [2, 4, 4, 3, 4];

class _Units extends StatelessWidget {
  const _Units();
  @override
  Widget build(BuildContext c) => Scaffold(
    appBar: AppBar(
      title: NooriText(_t(c, _units)),
      actions: [_source(c, _unitRefs)],
    ),
    body: ListView(
      padding: const EdgeInsets.all(14),
      children: [
        NooriText(
          _t(
            c,
            'সাধারণ অবস্থায় পাঁচ ওয়াক্ত। ওয়াক্ত বেছে অনুশীলন করুন।|Five daily prayers at home. Choose one to practise.|सामान्य स्थिति में पाँच नमाज़ें|عام حالات میں پانچ نمازیں|الصلوات الخمس في الحضر|Lima salat ketika mukim|Lima solat ketika bermukim|Mukim için beş vakit|Cinq prières hors voyage',
          ),
        ),
        for (int i = 0; i < 5; i++)
          _link(
            _t(c, _prayers[i]),
            Icons.mosque_outlined,
            () => _push(c, _Steps(units: dailyUnits[i])),
            end: CircleAvatar(
              backgroundColor: const Color(0xff124939),
              foregroundColor: noorGold,
              child: NooriText('${dailyUnits[i]}'),
            ),
          ),
        _link(
          _t(c, sections['friday']!),
          Icons.calendar_today,
          () => _push(c, const LearningLibrary(section: 'friday')),
        ),
      ],
    ),
  );
}

List<int> prayerSequence(int count) => [
  for (int n = 1; n <= count; n++) ...[
    if (n == 1) ...[0, 1],
    2,
    3,
    4,
    5,
    6,
    7,
    if (n == 2 && count > 2) 10,
    if (n == count) ...[8, 9],
  ],
];

class _Steps extends StatefulWidget {
  const _Steps({this.units = 2});
  final int units;
  @override
  State<_Steps> createState() => _StepState();
}

class _StepState extends State<_Steps> {
  int index = 0;
  Timer? auto;
  bool female = false;
  @override
  void dispose() {
    auto?.cancel();
    super.dispose();
  }

  void stop() {
    auto?.cancel();
    auto = null;
  }

  void move(int n) {
    setState(() {
      index = n;
      stop();
    });
  }

  @override
  Widget build(BuildContext c) {
    final seq = prayerSequence(widget.units),
        i = seq[index],
        last = seq.length - 1;
    final data =
        i == 10
            ? (
              'প্রথম বৈঠকে তাশাহহুদ|First sitting and tashahhud|पहली बैठक|پہلا قعدہ|التشهد الأول|Tahiyat awal|Tahiyat awal|İlk oturuş|Première assise',
              5,
              'bukhari:831',
            )
            : _stepData[i];
    final unit = seq.take(index).where((j) => j == 7).length + (i >= 8 ? 0 : 1);
    return Scaffold(
      appBar: AppBar(
        title: NooriText(_t(c, _steps)),
        actions: [_source(c, _stepRefs)],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Wrap(
              spacing: 8,
              children: [
                for (final f in [false, true])
                  ChoiceChip(
                    label: NooriText(
                      _t(
                        c,
                        f
                            ? 'নারী|Women|महिला|خواتین|نساء|Wanita|Wanita|Kadın|Femmes'
                            : 'পুরুষ|Men|पुरुष|مرد|رجال|Pria|Lelaki|Erkek|Hommes',
                      ),
                    ),
                    selected: f == female,
                    onSelected: (_) => setState(() => female = f),
                  ),
              ],
            ),
            LinearProgressIndicator(value: (index + 1) / seq.length),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: NooriText(
                '${_t(c, "রাকাত|Rakah|रकअत|رکعت|ركعة|Rakaat|Rakaat|Rekât|Unité")} $unit / ${widget.units}    ·    ${index + 1} / ${seq.length}',
              ),
            ),
            Container(
              height: 198,
              decoration: BoxDecoration(
                color: const Color(0xff083d31),
                borderRadius: BorderRadius.circular(22),
              ),
              child: CustomPaint(painter: _Pose(data.$2, female)),
            ),
            const SizedBox(height: 12),
            NooriText(
              _t(c, data.$1),
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            if (i == 1)
              const NooriText(
                'اللَّهُ أَكْبَرُ',
                style: TextStyle(fontSize: 27),
              ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                IconButton(
                  tooltip: MaterialLocalizations.of(c).previousPageTooltip,
                  onPressed: index == 0 ? null : () => move(index - 1),
                  icon: const Icon(Icons.arrow_back),
                ),
                IconButton(
                  tooltip: _t(
                    c,
                    'আবার|Restart|फिर से|دوبارہ|إعادة|Ulang|Ulang|Tekrar|Recommencer',
                  ),
                  onPressed: () => move(0),
                  icon: const Icon(Icons.replay),
                ),
                IconButton(
                  tooltip: _t(
                    c,
                    'স্বয়ংক্রিয়|Auto|स्वतः|خودکار|تلقائي|Otomatis|Auto|Otomatik|Auto',
                  ),
                  onPressed:
                      index == last
                          ? null
                          : () => setState(() {
                            if (auto != null) {
                              stop();
                              return;
                            }
                            auto = Timer.periodic(
                              const Duration(seconds: 6),
                              (_) => setState(() {
                                index++;
                                if (index == last) stop();
                              }),
                            );
                          }),
                  icon: Icon(auto == null ? Icons.play_arrow : Icons.pause),
                ),
                IconButton(
                  tooltip: MaterialLocalizations.of(c).nextPageTooltip,
                  onPressed: index == last ? null : () => move(index + 1),
                  icon: const Icon(Icons.arrow_forward),
                ),
              ],
            ),
            for (final r in data.$3.split(' '))
              _link(
                _ref(r),
                _verse(r) ? Icons.menu_book : Icons.open_in_new,
                () {
                  move(index);
                  _openRef(c, r);
                },
              ),
            NooriText(
              _t(
                c,
                'ভঙ্গির সংক্ষিপ্ত চিত্র। বিস্তারিত নিয়ম পড়ুন।|Posture overview. Read the full guide.|संक्षिप्त चित्र। पूरी विधि पढ़ें।|مختصر خاکہ۔ تفصیل پڑھیں۔|رسم توضيحي مختصر، اقرأ الدليل|Ilustrasi ringkas. Baca panduan.|Rajah ringkas. Baca panduan.|Özet çizim. Rehberi okuyun.|Schéma simplifié. Lire le guide.',
              ),
            ),
            _link(_t(c, sections['prayer']!), Icons.menu_book, () {
              move(index);
              _push(
                c,
                WorshipGuideScreen(
                  guide: WorshipGuide.prayer,
                  language: Localizations.localeOf(c).languageCode,
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}

// Side-view symbols for the principal postures. No facial features.
class _Pose extends CustomPainter {
  _Pose(this.pose, this.female);
  final int pose;
  final bool female;
  @override
  bool shouldRepaint(_Pose p) => pose != p.pose || female != p.female;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.translate(size.width / 2 - 90, 8);
    final ink =
        Paint()
          ..color = noorGold
          ..strokeCap = StrokeCap.round;
    void line(double a, double b, double x, double y, double w) {
      ink.strokeWidth = w;
      canvas.drawLine(Offset(a, b), Offset(x, y), ink);
    }

    line(12, 168, 168, 168, 3);
    ink.color = noorIvory;
    final (head, neck, hip, knee, ankle) = switch (pose) {
      3 => (
        const Offset(133, 78),
        const Offset(111, 78),
        const Offset(56, 78),
        const Offset(56, 120),
        const Offset(56, 158),
      ),
      4 => (
        const Offset(140, 149),
        const Offset(120, 133),
        const Offset(62, 92),
        const Offset(78, 156),
        const Offset(26, 156),
      ),
      5 => (
        const Offset(77, 62),
        const Offset(77, 87),
        const Offset(76, 144),
        const Offset(123, 156),
        const Offset(62, 156),
      ),
      _ => (
        const Offset(90, 28),
        const Offset(90, 53),
        const Offset(90, 99),
        const Offset(90, 128),
        const Offset(90, 156),
      ),
    };
    void join(Offset a, Offset b, double w) => line(a.dx, a.dy, b.dx, b.dy, w);
    join(ankle, knee, 13);
    join(knee, hip, 15);
    join(hip, neck, female ? 30 : 23);
    if (pose != 4 && pose != 5) join(ankle, ankle + const Offset(17, 0), 9);
    canvas.drawCircle(head, 15, ink);
    if (female) {
      join(head, neck, 33);
      join(hip, knee, 24);
    }
    ink.color = noorGold;
    final elbow = switch (pose) {
      1 => const Offset(128, 75),
      3 => const Offset(85, 98),
      4 => const Offset(98, 151),
      5 => const Offset(85, 129),
      _ => const Offset(105, 88),
    };
    join(neck, elbow, 8);
    join(elbow, switch (pose) {
      1 => const Offset(122, 38),
      2 => const Offset(116, 70),
      3 => knee,
      4 => const Offset(123, 160),
      5 => const Offset(120, 140),
      _ => const Offset(105, 111),
    }, 8);
    canvas.restore();
  }
}

class _Counters extends StatefulWidget {
  const _Counters();
  @override
  State<_Counters> createState() => _Counts();
}

class _Counts extends State<_Counters> {
  SharedPreferences? p;
  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((v) {
      if (mounted) setState(() => p = v);
    });
  }

  @override
  Widget build(BuildContext c) => Column(
    children: [
      for (final key in ['tawaf', 'sai'])
        Builder(
          builder: (c) {
            final k = 'learn.$key',
                n = (p?.getInt('learn.$key') ?? 0).clamp(0, 7);
            void change(int i) {
              p?.setInt(k, i);
              setState(() {});
            }

            return Card(
              child: Column(
                children: [
                  ListTile(
                    title: NooriText(
                      _t(
                        c,
                        key == 'tawaf'
                            ? 'তাওয়াফ|Tawaf|तवाफ़|طواف|الطواف|Tawaf|Tawaf|Tavaf|Tawaf'
                            : 'সাঈ|Sai|सई|سعی|السعي|Sai|Saie|Sa‘y|Saï',
                      ),
                    ),
                    trailing: NooriText('$n / 7'),
                  ),
                  LinearProgressIndicator(value: n / 7),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      IconButton(
                        onPressed: n == 0 ? null : () => change(n - 1),
                        icon: const Icon(Icons.remove),
                      ),
                      IconButton(
                        key: Key('add-$key'),
                        onPressed:
                            p == null || n == 7 ? null : () => change(n + 1),
                        icon: const Icon(Icons.add_circle),
                      ),
                      IconButton(
                        onPressed:
                            n == 0
                                ? null
                                : () async {
                                  final l = MaterialLocalizations.of(c);
                                  if (await showDialog<bool>(
                                            context: c,
                                            builder:
                                                (c) => AlertDialog(
                                                  title: NooriText('$n → 0?'),
                                                  actions: [
                                                    TextButton(
                                                      onPressed:
                                                          () => Navigator.pop(
                                                            c,
                                                            false,
                                                          ),
                                                      child: NooriText(
                                                        l.cancelButtonLabel,
                                                      ),
                                                    ),
                                                    TextButton(
                                                      onPressed:
                                                          () => Navigator.pop(
                                                            c,
                                                            true,
                                                          ),
                                                      child: NooriText(
                                                        l.okButtonLabel,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                          ) ==
                                          true &&
                                      mounted) {
                                    change(0);
                                  }
                                },
                        icon: const Icon(Icons.restart_alt),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        ),
    ],
  );
}

class _Quiz extends StatefulWidget {
  const _Quiz();
  @override
  State<_Quiz> createState() => _QuizState();
}

class _QuizState extends State<_Quiz> {
  int i = 0, score = 0;
  int? answer;
  @override
  Widget build(BuildContext c) {
    final l = Localizations.localeOf(c).languageCode;
    final questions = [
      for (final q in [(1, 1), (105, 1), (27, 18), (31, 13), (112, 1)])
        readings.firstWhere(
          (x) =>
              ['kids', 'start'].contains(x.section) &&
              x.references.first == '${q.$1}:${q.$2}',
        ),
    ];
    final q = questions[i];
    final options = [i, (i + 1) % 5, (i + 2) % 5]..sort();
    return Scaffold(
      appBar: AppBar(
        title: NooriText(_t(c, _quiz)),
        actions: [_source(c, q.references)],
      ),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          NooriText('${i + 1}/5   ·   ✓ $score'),
          _hero(
            _t(
              c,
              'কোন পাঠের আয়াত?|Which reading contains this verse?|किस पाठ की आयत?|کس سبق کی آیت؟|في أي درس هذه الآية؟|Ayat ini dari pelajaran mana?|Ayat ini daripada pelajaran mana?|Bu ayet hangi derste?|Dans quelle leçon figure ce verset ?',
            ),
            _ref(q.references.first),
            () => _openRef(c, q.references.first),
          ),
          _VerseBody(q.references.first, l),
          for (final n in options)
            _link(
              questions[n].label(l),
              answer == null
                  ? Icons.circle_outlined
                  : n == i
                  ? Icons.check_circle
                  : n == answer
                  ? Icons.cancel
                  : Icons.circle_outlined,
              () {
                if (answer == null) {
                  setState(() {
                    answer = n;
                    if (n == i) score++;
                  });
                }
              },
            ),
          if (answer != null)
            IconButton(
              onPressed:
                  () => setState(() {
                    i = (i + 1) % 5;
                    answer = null;
                    if (i == 0) score = 0;
                  }),
              icon: Icon(i == 4 ? Icons.replay : Icons.arrow_forward),
            ),
        ],
      ),
    );
  }
}
