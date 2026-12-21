part of 'short_surahs_screen.dart';

String hifzTitle(BuildContext c) => trN(
  c,
  'হিফজ অনুশীলন',
  'Hifz practice',
  'हिफ़्ज़ अभ्यास',
  'حفظ کی مشق',
  'تمرين الحفظ',
);
String audioTitle(BuildContext c) => trN(
  c,
  'অডিও সংরক্ষণ',
  'Audio storage',
  'ऑडियो संग्रह',
  'محفوظ آڈیو',
  'التسجيلات',
);
String _practiceUrl(int s, int a, bool husary) =>
    husary
        ? 'https://everyayah.com/data/Husary_128kbps/${s.toString().padLeft(3, '0')}${a.toString().padLeft(3, '0')}.mp3'
        : buildAyahAudioUrl(s, a);
Iterable<int> practiceOrder(int start, int end, int repeats) sync* {
  if (start < 1 || end < start || end > 286 || ![3, 5, 10].contains(repeats))
    throw const FormatException('Practice range');
  for (var round = 0; round < repeats; round++) {
    for (var i = start; i <= end; i++) {
      yield i;
    }
  }
}

class HifzScreen extends StatefulWidget {
  final ShortSurah surah;
  final int ayah;
  final bool husary;
  const HifzScreen(this.surah, this.ayah, this.husary, {super.key});
  @override
  State<HifzScreen> createState() => _HifzState();
}

class _HifzState extends State<HifzScreen> with WidgetsBindingObserver {
  late int first = widget.ayah, last = widget.ayah, current = widget.ayah;
  int repeats = 3, delay = 3, round = 1;
  bool hide = false, running = false, waiting = false;
  AudioPlayer? player;
  StreamSubscription<void>? sub;
  Timer? pause;
  Iterator<int>? order;
  int session = 0;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused && running) stop();
  }

  void stop() {
    session++;
    pause?.cancel();
    sub?.cancel();
    player?.dispose();
    player = null;
    if (mounted)
      setState(() {
        running = false;
        waiting = false;
      });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    session++;
    pause?.cancel();
    sub?.cancel();
    player?.dispose();
    super.dispose();
  }

  void start() {
    order = practiceOrder(first, last, repeats).iterator;
    final id = ++session;
    final audio = player = AudioPlayer();
    var step = 0;
    Future<void> next() async {
      if (!mounted || id != session) return;
      if (!order!.moveNext()) {
        stop();
        return;
      }
      setState(() {
        current = order!.current;
        waiting = false;
        running = true;
        round = 1 + step++ ~/ (last - first + 1);
      });
      try {
        await audio.play(
          UrlSource(_practiceUrl(widget.surah.number, current, widget.husary)),
        );
      } catch (_) {
        if (mounted && session == id) {
          stop();
          messageN(
            context,
            trN(
              context,
              'অডিও চালাতে ইন্টারনেট সংযোগ দেখুন।',
              'Check your connection for ayah streaming.',
            ),
          );
        }
      }
    }

    sub = audio.onPlayerComplete.listen((_) {
      if (id != session || !mounted || waiting) return;
      unawaited(
        QuranActivityTracker.instance.recordListening(
          widget.surah.number,
          current,
        ),
      );
      setState(() => waiting = true);
      pause = Timer(Duration(seconds: delay), next);
    });
    next();
  }

  Widget select(
    String label,
    int v,
    Iterable<int> values,
    ValueChanged<int> onChange,
  ) => Row(
    children: [
      Expanded(child: NooriText(label)),
      DropdownButton<int>(
        value: v,
        items: [
          for (final i in values)
            DropdownMenuItem(value: i, child: NooriText('$i')),
        ],
        onChanged: running ? null : (n) => setState(() => onChange(n!)),
      ),
    ],
  );
  @override
  Widget build(BuildContext c) => Scaffold(
    appBar: AppBar(title: companionTitle(hifzTitle(c))),
    body: ListView(
      padding: const EdgeInsets.all(18),
      children: [
        NooriText(
          '${trN(c, widget.surah.nameBn, getEnglishSurahName(widget.surah.number))} · ${widget.husary ? "Al-Husary" : "Alafasy"}',
        ),
        NooriText(
          trN(
            c,
            'আয়াতভিত্তিক অডিওর জন্য ইন্টারনেট প্রয়োজন।',
            'Ayah practice streams online.',
          ),
        ),
        select(
          trN(c, 'প্রথম আয়াত', 'First ayah'),
          first,
          Iterable.generate(widget.surah.ayahCount, (i) => i + 1),
          (n) {
            current = first = n;
            last = math.max(last, n);
          },
        ),
        select(
          trN(c, 'শেষ আয়াত', 'Last ayah'),
          last,
          Iterable.generate(
            widget.surah.ayahCount - first + 1,
            (i) => first + i,
          ),
          (n) => last = n,
        ),
        select(trN(c, 'পুরো অংশ পুনরাবৃত্তি', 'Repeat range'), repeats, [
          3,
          5,
          10,
        ], (n) => repeats = n),
        select(trN(c, 'বিরতি (সেকেন্ড)', 'Pause in seconds'), delay, [
          0,
          3,
          5,
          10,
          20,
          30,
        ], (n) => delay = n),
        FilledButton.icon(
          onPressed: running ? stop : start,
          icon: Icon(running ? Icons.stop : Icons.play_arrow),
          label: NooriText(
            running ? trN(c, 'থামান', 'Stop') : trN(c, 'শুরু', 'Start'),
          ),
        ),
        SwitchListTile(
          title: NooriText(trN(c, 'আয়াত লুকান', 'Hide ayah')),
          value: hide,
          onChanged: (v) => setState(() => hide = v),
        ),
        NooriText(
          '${widget.surah.number}:$current  ·  $round/$repeats  ${waiting ? trN(c, "এবার আপনি পড়ুন", "Your turn") : ""}',
          textAlign: TextAlign.center,
        ),
        if (!hide)
          NooriText(
            widget.surah.verses[current - 1].arabic,
            textDirection: TextDirection.rtl,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 31, height: 1.75),
          )
        else
          TextButton(
            onPressed: () => setState(() => hide = false),
            child: NooriText(trN(c, 'মিলিয়ে দেখুন', 'Reveal to check')),
          ),
      ],
    ),
  );
}

class AudioLibrary extends StatefulWidget {
  const AudioLibrary({super.key});
  @override
  State<AudioLibrary> createState() => _AudioLibraryState();
}

class _AudioLibraryState extends State<AudioLibrary> {
  final service = SurahAudioDownloadService.instance;
  List<(File, int)>? files;
  bool wifi = false;
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    final data = await service.storage();
    if (mounted)
      setState(() {
        files = data;
        wifi = p.getBool('quran_wifi_only') ?? false;
      });
  }

  String size(int bytes) => '${(bytes / 1048576).toStringAsFixed(1)} MB';
  @override
  Widget build(BuildContext c) => Scaffold(
    appBar: AppBar(title: companionTitle(audioTitle(c))),
    body: ListView(
      padding: const EdgeInsets.all(12),
      children: [
        SwitchListTile(
          title: NooriText(
            trN(c, 'শুধু Wi-Fi দিয়ে ডাউনলোড', 'Download over Wi-Fi only'),
          ),
          value: wifi,
          onChanged: (v) async {
            final prefs = await SharedPreferences.getInstance();
            await prefs.setBool('quran_wifi_only', v);
            if (mounted) setState(() => wifi = v);
          },
        ),
        NooriText(
          trN(
            c,
            'পূর্ণ সূরা নামাতে রিডারে কারি বেছে ডাউনলোড চাপুন।',
            'Choose the reciter and download the full surah from the reader.',
          ),
        ),
        if (files == null)
          const LinearProgressIndicator()
        else ...[
          ListTile(
            title: NooriText(size(files!.fold<int>(0, (a, b) => a + b.$2))),
          ),
          for (final (file, bytes) in files!)
            Builder(
              builder: (c) {
                final name = file.uri.pathSegments.last;
                final num = int.parse(RegExp(r'\d{3}').firstMatch(name)![0]!);
                return ListTile(
                  title: NooriText(
                    trN(c, getBengaliSurahName(num), getEnglishSurahName(num)),
                  ),
                  subtitle: NooriText(
                    '${name.startsWith("husary") ? "Al-Husary" : "Alafasy"} · ${size(bytes)} ${name.endsWith(".part") ? trN(c, "অসম্পূর্ণ", "partial") : ""}',
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () async {
                      if (await confirmN(
                        c,
                        trN(c, 'অডিও মুছবেন?', 'Delete audio?'),
                        name,
                      )) {
                        try {
                          await service.remove(file);
                          await load();
                        } catch (_) {
                          if (c.mounted)
                            messageN(
                              c,
                              trN(c, 'এখন মুছতে পারছেন না', 'File busy'),
                            );
                        }
                      }
                    },
                  ),
                );
              },
            ),
        ],
      ],
    ),
  );
}
