part of 'short_surahs_screen.dart';

const _parts = [3, 6, 10, 15, 19, 23, 27, 35, 39, 47, 56, 73, 85, 114];
const translationSources = {
  'id': (
    'indonesian_affairs',
    '1.0.1',
    'Bahasa Indonesia · Kementerian Agama RI',
  ),
  'ms': (
    'ms.basmeih',
    '2012-09-07',
    'Bahasa Melayu · Abdullah Muhammad Basmeih',
  ),
  'tr': ('turkish_rwwad', '1.0.4', 'Türkçe · Rowwad Translation Center'),
  'fr': ('french_rashid', '1.0.6', 'Français · Rachid Maach'),

  'hi': ('hindi_omari', '1.1.5', 'हिन्दी · Azizul Haq Al-Omari'),
  'ur': ('urdu_junagarhi', '1.1.3', 'اردو · محمد ابراہیم جوناگڑھی'),
};
String translationUrl(String lang, [int? chapter]) {
  if (lang == 'ms') return 'https://tanzil.net/trans/';
  final source = translationSources[lang]!.$1;
  return 'https://quranenc.com/en/browse/$source' +
      (chapter == null ? '' : '/$chapter');
}

String translationCredit(String lang) {
  final t = translationSources[lang]!;
  if (lang == 'ms') return '${t.$3} · Tanzil.net · ${t.$2}';
  return '${t.$3} · QuranEnc.com v${t.$2}';
}

Future<Map<int, List<(String, String)>>> loadExtraMeanings(
  String lang,
  Iterable<int> chapters,
) async {
  final source = translationSources[lang]!;
  final result = <int, List<(String, String)>>{};
  final ends = chapters.map((c) => _parts.firstWhere((p) => p >= c)).toSet();
  for (final end in ends) {
    final bytes = await rootBundle.load('assets/data/${lang}_$end.json.gz');
    final data = await compute(
      _unpack,
      bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes),
    );
    if (data['version'] != source.$2 || data['source'] != source.$1)
      throw const FormatException('Unknown translation');
    for (final c in chapters) {
      final entries = data['text']['$c'] as List?;
      if (entries == null) continue;
      if (entries.length != _surahInfo(c).ayahCount)
        throw const FormatException('Wrong verse count');
      result[c] = [
        for (final row in entries) (row[0] as String, row[1] as String? ?? ''),
      ];
    }
  }
  return result;
}

String normalizeAyahQuery(String value) {
  return numericInput(value.trim().toLowerCase())
      .replaceAll(
        RegExp(r'[\u0610-\u061a\u0640\u064b-\u065f\u0670\u06d6-\u06ed]'),
        '',
      )
      .replaceAll(RegExp('[ٱأإآ]'), 'ا')
      .replaceAll('য়', 'য়')
      .replaceAll('ড়', 'ড়')
      .replaceAll('ঢ়', 'ঢ়')
      .replaceAll(RegExp(r'\s+'), ' ');
}

(int, int)? parseAyahSearch(String input) {
  final m = RegExp(
    r'^([0-9]{1,3})\s*[:：]\s*([0-9]{1,3})$',
  ).firstMatch(normalizeAyahQuery(input));
  if (m == null) return null;
  final s = int.parse(m[1]!), a = int.parse(m[2]!);
  if (s < 1 || s > 114 || a < 1 || a > _surahInfo(s).ayahCount) return null;
  return (s, a);
}

typedef SearchHit = (int, int, String);
List<SearchHit> _searchBytes((List<List<int>>, String, String?) args) {
  final (parts, query, lang) = args;
  final out = <SearchHit>[];
  for (final data in parts) {
    final chapters = _unpack(data);
    if (lang != null) {
      final t = chapters['text'] as Map;
      for (final entry in t.entries) {
        final list = entry.value as List;
        for (var i = 0; i < list.length; i++) {
          final text = list[i][0] as String;
          if (normalizeAyahQuery(text).contains(query))
            out.add((int.parse(entry.key), i + 1, text));
        }
      }
      continue;
    }
    for (final chapter in chapters.values) {
      for (final v in chapter['verses']) {
        final text =
            v[RegExp(r'[\u0980-\u09ff]').hasMatch(query)
                    ? 'translation'
                    : RegExp(r'[\u0600-\u06ff]').hasMatch(query)
                    ? 'arabic'
                    : 'translation_en']
                as String;
        if (normalizeAyahQuery(text).contains(query))
          out.add((chapter['number'] as int, v['number'] as int, text));
      }
    }
  }
  return out;
}

Future<List<SearchHit>> findAyahs(String raw, {String? language}) async {
  final query = normalizeAyahQuery(raw);
  if (query.isEmpty) return [];
  final ref = parseAyahSearch(query);
  if (ref != null) {
    final chapter = await loadSurahByNumber(ref.$1);
    return [(ref.$1, ref.$2, chapter.verses[ref.$2 - 1].arabic)];
  }
  if (query.contains(':') || query.length < 2) return [];
  final lang =
      RegExp(r'[\u0900-\u097f]').hasMatch(query)
          ? 'hi'
          : language == 'ur' && RegExp(r'[\u0600-\u06ff]').hasMatch(query)
          ? 'ur'
          : extensionLocales.contains(language) &&
              !RegExp(r'[\u0600-\u06ff\u0980-\u09ff]').hasMatch(query)
          ? language
          : null;
  final bytes = <List<int>>[];
  for (final p in _parts) {
    final b = await rootBundle.load(
      'assets/data/${lang ?? 'mushaf'}_$p.json.gz',
    );
    bytes.add(b.buffer.asUint8List(b.offsetInBytes, b.lengthInBytes));
  }
  return compute(_searchBytes, (bytes, query, lang));
}

Future<void> openAyahN(BuildContext c, int chapter, int ayah) async {
  try {
    final surah = await loadSurahByNumber(chapter);
    if (!c.mounted) return;
    await Navigator.of(c).push<int>(
      MaterialPageRoute<int>(
        builder:
            (_) => ShortSurahDetailScreen(
              surah: surah,
              initialAyah: ayah,
              openedFromCatalog: true,
            ),
      ),
    );
  } catch (_) {
    if (c.mounted)
      messageN(c, _label(c, 'Offline text unavailable. Update Noori.'));
  }
}

String _searchTitle(BuildContext c) => trN(
  c,
  'আয়াত খুঁজুন',
  'Find an ayah',
  'आयत खोजें',
  'آیت تلاش کریں',
  'ابحث عن آية',
);

class AyahSearch extends StatefulWidget {
  const AyahSearch({super.key, this.query = ''});
  final String query;
  @override
  State<AyahSearch> createState() => _AyahSearchState();
}

class _AyahSearchState extends State<AyahSearch> {
  late final input = TextEditingController(text: widget.query);
  Future<List<SearchHit>>? hits;
  bool urdu = false;
  String? credit;
  @override
  void initState() {
    super.initState();
    if (widget.query.isNotEmpty)
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) run();
      });
  }

  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  void run() {
    FocusScope.of(context).unfocus();
    final ref = parseAyahSearch(input.text);
    if (ref != null) {
      openAyahN(context, ref.$1, ref.$2);
      return;
    }
    setState(() {
      credit =
          RegExp(r'[\u0900-\u097f]').hasMatch(input.text)
              ? 'hi'
              : urdu && RegExp(r'[\u0600-\u06ff]').hasMatch(input.text)
              ? 'ur'
              : null;
      final ui = Localizations.localeOf(context).languageCode;
      if (extensionLocales.contains(ui) &&
          !RegExp(
            r'[\u0600-\u06ff\u0980-\u09ff\u0900-\u097f]',
          ).hasMatch(input.text))
        credit = ui;
      hits = findAyahs(input.text, language: credit);
    });
  }

  @override
  Widget build(BuildContext c) => Scaffold(
    appBar: AppBar(title: companionTitle(_searchTitle(c))),
    body: SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: input,
              autofocus: widget.query.isEmpty,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => run(),
              decoration: InputDecoration(
                hintText: switch (Localizations.localeOf(c).languageCode) {
                  'id' => '2:255 · sabar · رزق',
                  'ms' => '2:255 · sabar · رزق',
                  'tr' => '2:255 · sabır · رزق',
                  'fr' => '2:255 · patience · رزق',
                  _ => '২:২৫৫ · ধৈর্য · رزق · forgiveness',
                },
                suffixIcon: IconButton(
                  icon: const Icon(Icons.search),
                  onPressed: run,
                ),
              ),
            ),
          ),
          if (Localizations.localeOf(c).languageCode == 'ur')
            FilterChip(
              label: const NooriText('اردو ترجمہ'),
              selected: urdu,
              onSelected: (v) {
                setState(() => urdu = v);
                if (input.text.isNotEmpty) run();
              },
            ),
          if (credit != null)
            NooriText(translationCredit(credit!), textAlign: TextAlign.center),
          Expanded(
            child:
                hits == null
                    ? Center(
                      child: UiCaption(
                        trN(
                          c,
                          'সূরা:আয়াত অথবা অন্তত দুই অক্ষর লিখুন',
                          'Enter surah:ayah or at least two letters',
                        ),
                      ),
                    )
                    : FutureBuilder<List<SearchHit>>(
                      future: hits,
                      builder: (c, s) {
                        if (s.connectionState != ConnectionState.done)
                          return const Center(
                            child: CircularProgressIndicator(),
                          );
                        if (s.hasError)
                          return Center(
                            child: NooriText(
                              _label(
                                c,
                                'Offline text unavailable. Update Noori.',
                              ),
                            ),
                          );
                        final list = s.data!;
                        if (list.isEmpty)
                          return Center(
                            child: NooriText(
                              trN(
                                c,
                                'মেলেনি। শব্দ বা আয়াত নম্বর দেখুন।',
                                'No matches. Check the word or reference.',
                              ),
                            ),
                          );
                        return ListView.builder(
                          itemCount: list.length,
                          itemBuilder: (c, i) {
                            final (chapter, ayah, text) = list[i];
                            return ListTile(
                              title: NooriText(
                                '${trN(c, _surahInfo(chapter).nameBn, _surahInfo(chapter).name)} · $chapter:$ayah',
                              ),
                              subtitle: NooriText(
                                text,
                                maxLines: 4,
                                overflow: TextOverflow.ellipsis,
                              ),
                              onTap: () => openAyahN(c, chapter, ayah),
                            );
                          },
                        );
                      },
                    ),
          ),
        ],
      ),
    ),
  );
}
