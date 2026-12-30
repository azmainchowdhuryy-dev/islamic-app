part of 'short_surahs_screen.dart';

String planTitle(BuildContext c) => trN(
  c,
  'খতমের পরিকল্পনা',
  'Khatam planner',
  'ख़त्म की योजना',
  'ختم کا منصوبہ',
  'خطة الختم',
);
DateTime _civil(DateTime t) => DateTime.utc(t.year, t.month, t.day);
String _dayKeyN(DateTime d) => d.toIso8601String().substring(0, 10);

class KhatamProgress {
  final int completed, today, goal, daysLeft;
  final int? nextPage;
  final (int, int)? next;
  final DateTime deadline;
  int get remaining => 604 - completed;
  KhatamProgress(
    this.completed,
    this.today,
    this.goal,
    this.daysLeft,
    this.nextPage,
    this.next,
    this.deadline,
  );
  static Future<KhatamProgress> from(
    SharedPreferences prefs,
    DateTime now,
  ) async {
    final date = _civil(now);
    final end =
        DateTime.tryParse(prefs.getString('quran_plan_until') ?? '') ?? date;
    final days = math.max(1, _civil(end).difference(date).inDays + 1);
    final offsets =
        (await (_quranDivisions ??= _loadQuranDivisionOffsets()))['pages']!;
    final refs = <(int, int)>[], dates = <String?>[];
    for (final info in _allSurahs) {
      final saved = <int, String>{};
      for (final entry
          in prefs.getStringList('quran_plan_chapter_${info.number}') ??
              const <String>[]) {
        final tokens = entry.split('@');
        if (tokens.length == 2 && DateTime.tryParse(tokens[1]) != null)
          saved[int.tryParse(tokens[0]) ?? 0] = tokens[1];
      }
      for (int i = 1; i <= info.ayahCount; i++) {
        refs.add((info.number, i));
        dates.add(saved[i]);
      }
    }
    int done = 0, today = 0;
    int? page;
    (int, int)? next;
    for (var i = 0; i < 604; i++) {
      final endIndex = i == 603 ? 6236 : offsets[i + 1];
      bool complete = true, latest = false;
      for (int j = offsets[i]; j < endIndex; j++) {
        if (dates[j] == null) {
          page ??= i + 1;
          next ??= refs[j];
          complete = false;
          break;
        }
        if (dates[j] == _dayKeyN(date)) latest = true;
      }
      if (complete) {
        done++;
        if (latest) today++;
      }
    }
    return KhatamProgress(
      done,
      today,
      ((604 - done + today) / days).ceil(),
      days,
      page,
      next,
      _civil(end),
    );
  }
}

Future<void> startKhatam(SharedPreferences p, int days, DateTime now) async {
  RangeError.checkValueInInterval(days, 1, 3650);
  await p.remove('quran_plan_until');
  for (final key
      in p
          .getKeys()
          .where((k) => k.startsWith('quran_plan_chapter_'))
          .toList()) {
    await p.remove(key);
  }
  await p.setString(
    'quran_plan_until',
    _dayKeyN(_civil(now).add(Duration(days: days - 1))),
  );
  await refreshPlanWidget(p);
}

class KhatamScreen extends StatefulWidget {
  const KhatamScreen({super.key});
  @override
  State<KhatamScreen> createState() => _KhatamState();
}

class _KhatamState extends State<KhatamScreen> {
  SharedPreferences? prefs;
  KhatamProgress? progress;
  bool busy = false;
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    final snapshot =
        p.containsKey('quran_plan_until')
            ? await KhatamProgress.from(p, DateTime.now())
            : null;
    if (mounted)
      setState(() {
        prefs = p;
        progress = snapshot;
        busy = false;
      });
  }

  Future<void> start(int? count) async {
    final p = prefs!;
    if (count == null) {
      final value = await askN(
        context,
        trN(context, 'কত দিনে খতম করবেন? (১–৩৬৫০)', 'Days (1–3650)'),
        numeric: true,
        limit: 4,
      );
      if (value == null || !mounted) return;
      count = int.tryParse(normalizeAyahQuery(value));
      if (count == null || count < 1 || count > 3650) {
        messageN(
          context,
          trN(context, '১–৩৬৫০ দিন বেছে নিন', 'Select 1–3650 days'),
        );
        return;
      }
    }
    if (progress != null &&
        !await confirmN(
          context,
          planTitle(context),
          trN(
            context,
            'নতুন খতম শুরু করবেন? চলতি পরিকল্পনার অগ্রগতি মুছে যাবে। পড়ার ইতিহাস থাকবে।',
            'Start over? This resets the current plan only. Your reading history stays.',
          ),
        ))
      return;
    if (!mounted) return;
    setState(() => busy = true);
    await startKhatam(p, count, DateTime.now());
    await load();
  }

  Future<void> finishPage(int page) async {
    final refs = await loadQuranDivisionLocations(isJuz: false, number: page);
    if (!mounted) return;
    final range =
        '${refs.first.$1}:${refs.first.$2} – ${refs.last.$1}:${refs.last.$2}';
    if (!await confirmN(
      context,
      trN(context, 'পৃষ্ঠা $page পড়েছি', 'I have read page $page'),
      trN(
        context,
        '$range · এই পৃষ্ঠার সব আয়াত পড়া হয়েছে?',
        '$range · Confirm that you read the whole page.',
      ),
    ))
      return;
    if (!mounted) return;
    setState(() => busy = true);
    final now = DateTime.now();
    try {
      for (final (s, a) in refs) {
        await QuranActivityTracker.instance.recordAyah(s, a, now: now);
      }
    } finally {
      await load();
    }
  }

  @override
  Widget build(BuildContext c) {
    final p = prefs, k = progress, day = _dayKeyN(DateTime.now());
    final bn = Localizations.localeOf(c).languageCode == 'bn';
    String n(Object v) => bn ? toBengaliDigits('$v') : '$v';
    int count(String key) => p?.getStringList('${key}_$day')?.length ?? 0;
    return Scaffold(
      backgroundColor:
          Theme.of(c).brightness == Brightness.dark ? noorEmerald : null,
      appBar: noorMasthead(title: planTitle(c)),
      body:
          p == null || busy
              ? const Center(child: CircularProgressIndicator())
              : ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  NoorSeasonPanel(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          UiCaption(
                            trN(c, 'আজকের তিলাওয়াত', 'Today'),
                            style: Theme.of(c).textTheme.titleLarge?.copyWith(
                              color: seasonInk(c),
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 12),
                          NooriText(
                            '${trN(c, "শেষ দেখা", "Last viewed")}   ${n(p.getString(_quranLocationKey) ?? "·")}',
                          ),
                          NooriText(
                            '${trN(c, "পড়েছি", "Confirmed ayahs")}   ${n(count("quran_confirmed"))}',
                          ),
                          NooriText(
                            '${trN(c, "শুনেছি", "Listened")}   ${n(count("quran_heard"))} ${trN(c, "আয়াত", "ayahs")} · ${n(count("quran_heard_surah"))} ${trN(c, "পূর্ণ সূরা", "full surahs")}',
                          ),
                          const SizedBox(height: 8),
                          UiCaption(
                            trN(
                              c,
                              'আয়াত পড়ার পর ‘পড়েছি’ চাপুন। শুধু দেখলে বা শুনলে খতমে যোগ হবে না।',
                              'Confirm each ayah after reading. Viewing and listening do not advance your plan.',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (k != null) ...[
                    NoorSeasonPanel(
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            NooriText(
                              k.remaining == 0
                                  ? trN(c, 'খতম সম্পন্ন', 'Khatam completed')
                                  : trN(
                                    c,
                                    'আজকের লক্ষ্য · ${n(k.today)}/${n(k.goal)} পৃষ্ঠা',
                                    'Today · ${k.today}/${k.goal} pages',
                                  ),
                              style: Theme.of(c).textTheme.titleLarge?.copyWith(
                                color: seasonInk(c),
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 14),
                            LinearProgressIndicator(value: k.completed / 604),
                            const SizedBox(height: 12),
                            NooriText(
                              trN(
                                c,
                                '${n(k.completed)} পৃষ্ঠা শেষ · বাকি ${n(k.remaining)}',
                                '${k.completed} pages completed · ${k.remaining} left',
                              ),
                            ),
                            NooriText(
                              '${trN(c, "শেষ করার লক্ষ্য", "Target date")}  ${n(_dayKeyN(k.deadline))}',
                            ),
                            if (k.remaining > 0 &&
                                k.deadline.isBefore(_civil(DateTime.now())))
                              NooriText(
                                trN(
                                  c,
                                  'লক্ষ্যের তারিখ পেরিয়েছে। বাকি অংশ চালিয়ে যান।',
                                  'Your target has passed. Continue where you left off.',
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    if (k.next != null) ...[
                      ActionN(
                        Icons.menu_book_outlined,
                        trN(
                          c,
                          'পৃষ্ঠা ${n(k.nextPage!)} থেকে পড়ুন',
                          'Continue on page ${k.nextPage}',
                        ),
                        () async {
                          await openAyahN(c, k.next!.$1, k.next!.$2);
                          await load();
                        },
                        detail: '${k.next!.$1}:${k.next!.$2}',
                      ),
                      OutlinedButton(
                        onPressed: () => finishPage(k.nextPage!),
                        child: NooriText(
                          trN(
                            c,
                            'পৃষ্ঠা ${n(k.nextPage!)} পুরোটা পড়েছি',
                            'I read all of page ${k.nextPage}',
                          ),
                        ),
                      ),
                    ],
                  ],
                  const SizedBox(height: 18),
                  UiCaption(
                    trN(c, 'নতুন পরিকল্পনা', 'New plan'),
                    style: Theme.of(c).textTheme.titleMedium,
                  ),
                  NoorSeasonPanel(
                    padding: const EdgeInsets.all(14),
                    child: Wrap(
                      spacing: 8,
                      children: [
                        for (final i in [10, 15, 30, 60, 90, 180])
                          ActionChip(
                            side: seasonLine,
                            shape: seasonPill,
                            backgroundColor: noorEmerald,
                            labelStyle: const TextStyle(
                              fontFamily: 'Roboto',
                              color: noorIvory,
                              fontSize: 14,
                            ),
                            label: NooriText(
                              '${n(i)} ${trN(c, "দিন", "days")}',
                            ),
                            onPressed: () => start(i),
                          ),
                        ActionChip(
                          side: seasonLine,
                          shape: seasonPill,
                          backgroundColor: noorEmerald,
                          labelStyle: const TextStyle(
                            fontFamily: 'Roboto',
                            color: noorIvory,
                            fontSize: 14,
                          ),
                          label: UiCaption(trN(c, 'নিজে ঠিক করুন', 'Custom')),
                          onPressed: () => start(null),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
    );
  }
}
