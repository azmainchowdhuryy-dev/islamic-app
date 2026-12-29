import '../../core/localization/app_strings.dart';
import 'noori_text.dart';
import '../../features/settings/screens/reading_month.dart';
import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../../features/quran/screens/short_surahs_screen.dart';
import '../../features/hadith/screens/hadith_detail_screen.dart';
import '../../features/hadith/models/hadith.dart';
import 'content_actions.dart';
import 'noor_emerald_style.dart';

typedef Entry = Map<String, dynamic>;
Future<List<Entry>> libraryRows() async {
  final rows = <Entry>[];
  for (final kind in ['dua', 'hadith']) {
    final list =
        jsonDecode(await rootBundle.loadString('assets/data/$kind.json'))
            as List;
    for (final row in list.where((r) => r['verified'] == true)) {
      rows.add({...row as Entry, 'kind': kind});
    }
  }
  return rows;
}

String aliasQuery(String raw) {
  final q = normalizeAyahQuery(raw);
  return const {
        'ghum': 'ঘুম',
        'ghumanor dua': 'ঘুম',
        'ghumer dua': 'ঘুম',
        'sleeping dua': 'sleep',
        'dua before sleeping': 'sleep',
        'namaj': 'সালাত',
        'roja': 'রোজা',
        'sabr': 'patience',
        'rizq': 'provision',
        'ayat ul kursi': '2:255',
        'ayatul kursi': '2:255',
        'al fatiha': '1:1',
        'fatiha': '1:1',
      }[q] ??
      q;
}

Future<void> openContent(BuildContext c, String path) async {
  final p = path.split('/');
  if (p.first == 'quran') {
    final ref = parseAyahSearch('${p[1]}:${p.length == 3 ? p[2] : 1}');
    if (ref == null) throw const FormatException();
    return openAyahN(c, ref.$1, ref.$2);
  }
  final row = (await libraryRows()).firstWhere(
    (r) => r['kind'] == p.first && r['id'] == p.last,
  );
  if (!c.mounted) return;
  if (p.first == 'hadith') {
    await Navigator.push(
      c,
      MaterialPageRoute(
        builder: (_) => HadithDetailScreen(hadith: Hadith.fromJson(row)),
      ),
    );
    return;
  }
  final bn = Localizations.localeOf(c).languageCode == 'bn';
  final meaning =
      row[bn ? 'bangla_translation' : 'english_translation'] as String;
  final source = '${row["source"]} · ${row["reference"]}';
  final title =
      bn
          ? (row['title_bn'] as String? ?? 'দোয়া')
          : (row['title_en'] as String? ?? 'Dua');
  await Navigator.push(
    c,
    MaterialPageRoute(
      builder:
          (_) => Scaffold(
            backgroundColor: noorEmerald,
            appBar: noorAppBar(title: title),
            body: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Text(
                  row['arabic_text'],
                  textDirection: TextDirection.rtl,
                  style: const TextStyle(
                    fontSize: 26,
                    height: 1.8,
                    color: noorIvory,
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  meaning,
                  style: const TextStyle(fontSize: 18, color: noorIvory),
                ),
                const SizedBox(height: 18),
                Text(source, style: const TextStyle(color: noorGold)),
                SourceActions(
                  title,
                  row['arabic_text'],
                  meaning,
                  source,
                  path: path,
                ),
              ],
            ),
          ),
    ),
  );
}

class LibrarySearch extends StatefulWidget {
  const LibrarySearch({super.key});
  @override
  State<LibrarySearch> createState() => _LibrarySearchState();
}

class _LibrarySearchState extends State<LibrarySearch> {
  late final rows = libraryRows();
  final input = TextEditingController();
  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  Future<List<(String, String)>>? hits;
  Future<List<(String, String)>> search(String raw, String lang) async {
    final q = aliasQuery(raw);
    if (q.length < 2) return [];
    final ref = parseAyahSearch(q);
    if (ref != null) {
      final surah = await loadSurahByNumber(ref.$1);
      return [
        (
          'quran/${ref.$1}/${ref.$2}',
          '${ref.$1}:${ref.$2} · ${surah.verses[ref.$2 - 1].arabic}',
        ),
      ];
    }
    final results = <(String, String)>[];
    for (final row in await rows) {
      final text = [
        'title_bn',
        'title_en',
        'source',
        'reference',
        'arabic_text',
        'category_en',
        'category_bn',
        'category',
        'bangla_translation',
        'english_translation',
      ].map((k) => row[k] ?? '').join(' ');
      if (normalizeAyahQuery(text).contains(q))
        results.add((
          '${row["kind"]}/${row["id"]}',
          '${row["reference"]} · ${row[lang == "bn" ? "bangla_translation" : "english_translation"]}',
        ));
    }
    for (final (s, a, t) in await findAyahs(q, language: lang)) {
      results.add(('quran/$s/$a', '$s:$a · $t'));
    }
    return results;
  }

  @override
  Widget build(BuildContext context) {
    final lang = Localizations.localeOf(context).languageCode;

    final strings = AppStrings(lang);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final accent = dark ? noorGold : noorEmerald;
    void submit(String raw) {
      FocusScope.of(context).unfocus();
      input.text = raw;
      final next = raw.trim().isEmpty ? null : search(raw, lang);
      setState(() {
        hits = next;
      });
    }

    return Scaffold(
      backgroundColor: dark ? noorEmerald : null,
      appBar: noorAppBar(title: readingLabel(context, 0)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: input,
              maxLength: 100,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                counterText: '',
                prefixIcon: IconButton(
                  icon: Icon(Icons.search, color: accent),
                  onPressed: () => submit(input.text),
                ),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () => submit(''),
                ),
                hintText: '2:255 · ঘুম · ghum · patience',
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(28),
                  borderSide: BorderSide(color: accent),
                ),
              ),
              onChanged: (_) {
                if (hits != null) setState(() => hits = null);
              },
              onSubmitted: submit,
            ),
          ),
          if (hits == null)
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  for (final item in [
                    (Icons.menu_book, 'nav_quran', ['2:255', '1:1', '94:5']),
                    (
                      Icons.auto_stories_outlined,
                      'hadith',
                      lang == 'bn'
                          ? ['নিয়ত', 'সালাত', 'ধৈর্য']
                          : ['patience', 'intention', 'prayer'],
                    ),
                    (
                      Icons.volunteer_activism_outlined,
                      'dua',
                      lang == 'bn'
                          ? ['ঘুম', 'রিজিক', 'ক্ষমা']
                          : ['sleep', 'mercy', 'forgiveness'],
                    ),
                  ])
                    Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(16),
                      decoration:
                          dark
                              ? noorPanel()
                              : BoxDecoration(
                                color:
                                    Theme.of(
                                      context,
                                    ).colorScheme.surfaceContainerLow,
                                borderRadius: BorderRadius.circular(16),
                              ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(item.$1, color: accent),
                              const SizedBox(width: 8),
                              Expanded(
                                child: NooriText(
                                  strings.t(item.$2),
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: accent,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 10,
                            children: [
                              for (final q in item.$3)
                                ActionChip(
                                  label: NooriText(strings.digits(q)),
                                  onPressed: () => submit(strings.digits(q)),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          if (hits != null)
            Expanded(
              child: FutureBuilder<List<(String, String)>>(
                future: hits,
                builder: (c, s) {
                  if (s.hasError) return const Icon(Icons.error_outline);
                  if (s.connectionState != ConnectionState.done)
                    return const Center(child: CircularProgressIndicator());
                  final list = s.data!;
                  if (list.isEmpty)
                    return Center(child: Text(readingLabel(context, 12)));
                  return ListView.builder(
                    itemCount: list.length,
                    itemBuilder: (c, i) {
                      final (path, text) = list[i];
                      return ListTile(
                        title: NooriText(
                          text,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: NooriText(
                          strings.t(
                            path.startsWith('quran/')
                                ? 'nav_quran'
                                : path.split('/').first,
                          ),
                          style: TextStyle(color: accent),
                        ),
                        trailing: Icon(Icons.chevron_right, color: accent),
                        onTap: () => openContent(c, path),
                      );
                    },
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}
