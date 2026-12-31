part of 'library.dart';

const _recitation = {
  1: 'اللَّهُ أَكْبَرُ',
  3: 'سُبْحَانَ رَبِّيَ الْعَظِيمِ',
  4: 'سَمِعَ اللَّهُ لِمَنْ حَمِدَهُ\nرَبَّنَا لَكَ الْحَمْدُ',
  5: 'سُبْحَانَ رَبِّيَ الْأَعْلَى',
  7: 'سُبْحَانَ رَبِّيَ الْأَعْلَى',
};
const _stepData = [
  (
    'নিয়ত ও কিবলা|Intention and qibla|नीयत और क़िबला|نیت اور قبلہ|النية والقبلة|Niat dan kiblat|Niat dan kiblat|Niyet ve kıble|Intention et qibla',
    '2:144 bukhari:1',
  ),
  (
    'দাঁড়িয়ে তাকবির|Opening takbir|तकबीर|تکبیر|تكبيرة الإحرام|Takbir pembuka|Takbiratul ihram|İftitah tekbiri|Takbir initial',
    'bukhari:735 bukhari:757',
  ),
  (
    'সূরা ফাতিহা পড়ুন|Recite Al-Fatiha|फ़ातिहा पढ़ें|فاتحہ پڑھیں|قراءة الفاتحة|Baca Al-Fatihah|Baca al-Fatihah|Fâtiha okuyun|Réciter Al-Fatiha',
    '1:1 1:2 1:3 1:4 1:5 1:6 1:7 bukhari:756',
  ),
  (
    'রুকুতে স্থির হোন|Pause in bowing|रुकू में ठहरें|رکوع میں ٹھہریں|الطمأنينة في الركوع|Tenang saat rukuk|Tenang ketika rukuk|Rükûda bekleyin|Marquer une pause en inclinaison',
    'bukhari:757 muslim:772',
  ),
  (
    'সোজা হয়ে দাঁড়ান|Stand upright|सीधे खड़े हों|سیدھے کھڑے ہوں|الاعتدال قائمًا|Berdiri tegak|Berdiri tegak|Doğrulun|Se redresser',
    'bukhari:757 bukhari:789',
  ),
  (
    'প্রথম সিজদায় স্থির হোন|Pause in the first prostration|पहला सजदा|پہلا سجدہ|السجدة الأولى|Sujud pertama|Sujud pertama|İlk secde|Première prosternation',
    'bukhari:793 muslim:772',
  ),
  (
    'দুই সিজদার মাঝে বসুন|Sit between prostrations|दो सजदों के बीच बैठें|دو سجدوں کے درمیان بیٹھیں|الجلسة بين السجدتين|Duduk antara dua sujud|Duduk antara dua sujud|İki secde arası oturuş|Assise entre les prosternations',
    'bukhari:793 muslim:772',
  ),
  (
    'দ্বিতীয় সিজদা|Second prostration|दूसरा सजदा|دوسرا سجدہ|السجدة الثانية|Sujud kedua|Sujud kedua|İkinci secde|Seconde prosternation',
    'bukhari:793 muslim:772',
  ),
  (
    'শেষ বৈঠকে তাশাহহুদ ও দরুদ|Final sitting and blessings|अंतिम बैठक और दरूद|آخری قعدہ اور درود|التشهد الأخير والصلاة على النبي|Tahiyat akhir dan selawat|Tahiyat akhir dan selawat|Son oturuş ve salavat|Dernière assise et salutations',
    'bukhari:831 bukhari:6357',
  ),
  (
    'সালাম|Taslim|सलाम|سلام|التسليم|Salam|Salam|Selam|Salutations finales',
    'bukhari:838 muslim:582',
  ),
];
final _stepRefs = _stepData.expand((s) => s.$2.split(' ')).toSet();
const _prayers = [
  'ফজর|Fajr|फ़ज्र|فجر|الفجر|Subuh|Subuh|Sabah|Fajr',
  'যোহর|Dhuhr|ज़ुहर|ظہر|الظهر|Zuhur|Zohor|Öğle|Dhuhr',
  'আসর|Asr|अस्र|عصر|العصر|Asar|Asar|İkindi|Asr',
  'মাগরিব|Maghrib|मग़रिब|مغرب|المغرب|Magrib|Maghrib|Akşam|Maghrib',
  'ইশা|Isha|इशा|عشاء|العشاء|Isya|Isyak|Yatsı|Icha',
];
final _unitRefs = {
  'fiqh:units',
  'fiqh:sunnah',
  'tirmidhi:415',
  'abudawud:1422',
  'nasai:1420',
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
            'হানাফি মতে একটি প্রচলিত ক্রম। নফল ঐচ্ছিক। ওয়াক্তে চাপলে শুধু ফরজের ধাপ খুলবে।|A Hanafi example. Nafl is optional. Tap a prayer for its fard steps only.|हनफ़ी क्रम। नफ़्ल वैकल्पिक है। समय दबाकर फ़र्ज़ सीखें।|حنفی ترتیب۔ نفل اختیاری ہیں۔ فرض کے لیے وقت منتخب کریں۔|مثال حنفي، النفل اختياري. اختر الصلاة لخطوات الفرض فقط.|Contoh Hanafi. Nafl opsional. Ketuk untuk langkah fardu.|Contoh Hanafi. Nafl pilihan. Tekan untuk langkah fardu.|Hanefi örneği. Nafile isteğe bağlıdır. Farz için vakti seçin.|Exemple hanafite. Nafl facultatif. Touchez la prière pour les étapes du fard.',
          ),
        ),
        for (int i = 0; i < 5; i++) _chart(c, i),
        NooriText(
          _t(
            c,
            'জুমা · ২ ফরজ|Friday · 2 fard|जुमा · 2 फ़र्ज़|جمعہ · ۲ فرض|الجمعة · ركعتان فرض|Jumat · 2 fardu|Jumaat · 2 fardu|Cuma · 2 farz|Vendredi · 2 fard',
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

const _female = {
  0: 'w1',
  2: 'wstand',
  3: 'wruku',
  5: 'wsujud',
  6: 'w2',
  7: 'w5',
  8: 'w2',
  10: 'w2',
};
const _male = {
  0: 'prayer',
  1: 'takbir',
  2: 'qiyam',
  3: 'ruku',
  4: 'upright',
  5: 'sajda',
  6: 'iftirash',
  7: 'sajda',
  8: 'sit',
  9: 'right',
  10: 'sit',
};
List<String> prayerPhotos(int step, {required bool female}) => [
  (female ? _female[step] : null) ?? _male[step]!,
  if (step == 9) 'left',
];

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
              'bukhari:831',
            )
            : _stepData[i];
    final unit = seq.take(index).where((j) => j == 7).length + (i >= 8 ? 0 : 1);
    return Scaffold(
      appBar: AppBar(
        title: NooriText(_t(c, _steps)),
        actions: [
          _source(c, {..._stepRefs, ..._prayerCredits}),
        ],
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
            NooriText(
              _t(c, data.$1),
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            if (_recitation[i] case final String text)
              NooriText(
                text,
                style: const TextStyle(fontSize: 27, height: 1.7),
              ),

            if (female && !_female.containsKey(i))
              NooriText(
                _t(
                  c,
                  'এই ধাপে ভঙ্গি বোঝাতে একজন পুরুষের ছবি দেখানো হয়েছে।|A man demonstrates this movement.|इस चरण में पुरुष का उदाहरण है।|اس حرکت کی مثال مرد کی تصویر میں ہے۔|يوضّح رجل هذه الحركة.|Gerakan ini dicontohkan oleh pria.|Gerakan ini ditunjukkan oleh lelaki.|Bu hareketi bir erkek gösteriyor.|Un homme montre ce mouvement.',
                ),
              ),
            for (final name in prayerPhotos(i, female: female)) ...[
              if (i == 9)
                NooriText(
                  _t(
                    c,
                    name == 'right'
                        ? '১. ডানে|1. Right|१. दाएँ|۱۔ دائیں|١. اليمين|1. Kanan|1. Kanan|1. Sağ|1. À droite'
                        : '২. বামে|2. Left|२. बाएँ|۲۔ بائیں|٢. اليسار|2. Kiri|2. Kiri|2. Sol|2. À gauche',
                  ),
                ),
              _Photo(name),
            ],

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
            for (final r in data.$2.split(' ')) ...[
              if (i == 2 && _verse(r))
                _VerseBody(r, Localizations.localeOf(c).languageCode),
              _link(
                _ref(r),
                _verse(r) ? Icons.menu_book : Icons.open_in_new,
                () {
                  move(index);
                  _openRef(c, r);
                },
              ),
            ],
            NooriText(
              _t(
                c,
                'ছবিগুলো উদাহরণ। প্রতিটি ধাপের নির্দেশনা পড়ুন।|Photos are examples. Follow each written step.|चित्र उदाहरण हैं। निर्देश पढ़ें।|تصاویر مثالیں ہیں۔ ہدایات پڑھیں۔|الصور أمثلة. اقرأ التعليمات.|Foto hanya contoh. Baca petunjuk.|Foto sebagai contoh. Baca arahan.|Fotoğraflar örnektir. Talimatı okuyun.|Photos indicatives. Lisez les étapes.',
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
