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
  final rows = libraryRows();
  Future<List<(String, String)>>? hits;
  Future<List<(String, String)>> search(String raw, String lang) async {
    final q = aliasQuery(raw);
    if (q.length < 2) return [];
    final results = <(String, String)>[];
    for (final row in await rows) {
      final text = [
        'title_bn',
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

    return Scaffold(
      appBar: noorAppBar(title: readingLabel(context, 0)),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              autofocus: true,
              maxLength: 100,
              textInputAction: TextInputAction.search,
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search),
                hintText: '2:255 · ঘুম · ghum · patience',
              ),
              onSubmitted: (q) => setState(() => hits = search(q, lang)),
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
                        title: Text(
                          text,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Text(path.split('/').first),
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
