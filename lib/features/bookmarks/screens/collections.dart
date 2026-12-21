import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/database/app_database.dart';
import '../../../shared/widgets/companion.dart';
import '../../../shared/widgets/noori_text.dart';
import '../../../shared/widgets/content_actions.dart';
import '../../hadith/repositories/hadith_repository.dart';
import '../../hadith/screens/hadith_detail_screen.dart';
import '../../quran/screens/short_surahs_screen.dart';

String collectionTitle(BuildContext c) => trN(
  c,
  'বুকমার্ক ফোল্ডার',
  'Bookmark folders',
  'बुकमार्क फ़ोल्डर',
  'بک مارک فولڈر',
  'مجلدات المحفوظات',
);
const foldersKey = 'noor_saved_collections_v1';

class Collections extends StatefulWidget {
  const Collections({super.key});
  @override
  State<Collections> createState() => _CollectionState();
}

typedef _Entry =
    ({String id, String title, String description, VoidCallback open});

class _CollectionState extends State<Collections> {
  late SharedPreferences prefs;
  final folders = <String, Set<String>>{};
  final entries = <_Entry>[];
  String? selected;
  bool loading = true, error = false;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) load();
    });
  }

  Future<void> load() async {
    final bn = Localizations.localeOf(context).languageCode == 'bn';
    try {
      prefs = await SharedPreferences.getInstance();
      final data = jsonDecode(prefs.getString(foldersKey) ?? '{}') as Map;
      folders.clear();
      entries.clear();
      data.forEach((k, v) {
        folders[k] = (v as List).cast<String>().toSet();
      });
      final bookmarks = await AppDatabase.instance.getBookmarks();
      for (final row in bookmarks) {
        if (row['item_type'] != 'quran_ayah') continue;
        final id = row['item_id'] as String, ref = parseAyahSearch(id);
        if (ref == null) continue;
        entries.add((
          id: 'verse/$id',
          title: bn ? getBengaliSurahName(ref.$1) : getEnglishSurahName(ref.$1),
          description: id,
          open: () async {
            await openAyahN(context, ref.$1, ref.$2);
            if (mounted) await load();
          },
        ));
      }
      final hs = (prefs.getStringList('noor_saved_hadith_ids') ?? []).toSet();
      if (hs.isNotEmpty)
        for (final h in await HadithRepository().loadVerified()) {
          if (!hs.contains(h.id)) continue;
          entries.add((
            id: 'hadith/${h.id}',
            title: '${bn ? "হাদিস" : "Hadith"} · ${h.reference}',
            description: bn ? h.banglaTranslation : h.englishTranslation,
            open: () => openN(context, HadithDetailScreen(hadith: h)),
          ));
        }
      final ds = (prefs.getStringList('noor_saved_dua_ids') ?? []).toSet();
      if (ds.isNotEmpty)
        for (final d
            in jsonDecode(await rootBundle.loadString('assets/data/dua.json'))
                as List) {
          if (!ds.contains(d['id']) || d['verified'] != true) continue;
          final title = bn ? 'দোয়া' : 'Dua',
              source = '${d["source"]} · ${d["reference"]}';
          final String text =
              bn || (d['english_translation'] ?? '').isEmpty
                  ? d['bangla_translation']
                  : d['english_translation'];
          entries.add((
            id: 'dua/${d["id"]}',
            title: '$title · ${d["reference"]}',
            description: text,
            open:
                () => openN(
                  context,
                  Scaffold(
                    backgroundColor: const Color(0xff063325),
                    appBar: AppBar(title: NooriText(title)),
                    body: ListView(
                      padding: const EdgeInsets.all(18),
                      children: [
                        NooriText(
                          d['arabic_text'],
                          textDirection: TextDirection.rtl,
                          style: const TextStyle(
                            fontSize: 25,
                            height: 1.75,
                            color: Colors.white,
                          ),
                        ),
                        NooriText(
                          text,
                          style: const TextStyle(
                            fontSize: 18,
                            height: 1.6,
                            color: Colors.white,
                          ),
                        ),
                        NooriText(
                          source,
                          style: const TextStyle(color: Color(0xffffdc8d)),
                        ),
                        SourceActions(title, d['arabic_text'], text, source),
                      ],
                    ),
                  ),
                ),
          ));
        }
    } catch (_) {
      error = true;
    }
    if (mounted) setState(() => loading = false);
  }

  Future<void> save() async {
    await prefs.setString(
      foldersKey,
      jsonEncode(folders.map((k, v) => MapEntry(k, v.toList()))),
    );
    if (mounted) setState(() {});
  }

  Future<void> create([String? old]) async {
    final value = await askN(
      context,
      trN(context, 'ফোল্ডারের নাম', 'Folder name'),
      value: old ?? '',
      limit: 32,
    );
    if (value == null || !mounted || value == old) return;
    if (folders.containsKey(value)) {
      messageN(
        context,
        trN(context, 'এই নামে ফোল্ডার আছে', 'Name already in use'),
      );
      return;
    }
    folders[value] = folders.remove(old) ?? <String>{};
    if (old != null) selected = value;
    await save();
  }

  Future<void> assign(_Entry e) async {
    if (folders.isEmpty) await create();
    if (folders.isEmpty || !mounted) return;
    final chosen =
        folders.keys.where((k) => folders[k]!.contains(e.id)).toSet();
    final ok = await showDialog<bool>(
      context: context,
      builder:
          (d) => StatefulBuilder(
            builder:
                (c, refresh) => AlertDialog(
                  title: NooriText(e.title),
                  content: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (final name in folders.keys)
                          CheckboxListTile(
                            value: chosen.contains(name),
                            title: NooriText(name),
                            onChanged:
                                (v) => refresh(() {
                                  if (v == true) {
                                    chosen.add(name);
                                  } else {
                                    chosen.remove(name);
                                  }
                                }),
                          ),
                      ],
                    ),
                  ),
                  actions: [
                    FilledButton(
                      onPressed: () => Navigator.pop(c, true),
                      child: NooriText(
                        MaterialLocalizations.of(c).okButtonLabel,
                      ),
                    ),
                  ],
                ),
          ),
    );
    if (ok != true) return;
    folders.forEach((k, ids) {
      if (chosen.contains(k)) {
        ids.add(e.id);
      } else {
        ids.remove(e.id);
      }
    });
    await save();
  }

  @override
  Widget build(BuildContext c) {
    final shown =
        entries
            .where(
              (e) =>
                  selected == null || folders[selected]?.contains(e.id) == true,
            )
            .toList();
    return Scaffold(
      appBar: AppBar(
        title: companionTitle(collectionTitle(c)),
        actions: [
          IconButton(
            tooltip: trN(c, 'নতুন ফোল্ডার', 'New folder'),
            icon: const Icon(Icons.create_new_folder_outlined),
            onPressed: loading || error ? null : () => create(),
          ),
        ],
      ),
      body:
          loading
              ? const Center(child: CircularProgressIndicator())
              : error
              ? Center(
                child: NooriText(
                  trN(c, 'বুকমার্ক লোড হয়নি', 'Could not load bookmarks'),
                ),
              )
              : ListView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: shown.length + 1,
                itemBuilder: (c, i) {
                  if (i == 0)
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 8,
                          children: [
                            for (final k in <String?>[null, ...folders.keys])
                              ChoiceChip(
                                label: NooriText(k ?? trN(c, 'সব', 'All')),
                                selected: selected == k,
                                onSelected: (_) => setState(() => selected = k),
                              ),
                          ],
                        ),
                        if (selected != null)
                          Wrap(
                            children: [
                              TextButton.icon(
                                onPressed: () => create(selected),
                                icon: const Icon(Icons.edit_outlined),
                                label: NooriText(trN(c, 'নাম বদলান', 'Rename')),
                              ),
                              TextButton.icon(
                                onPressed: () async {
                                  if (await confirmN(
                                    c,
                                    trN(c, 'ফোল্ডার মুছবেন?', 'Delete folder?'),
                                    trN(
                                      c,
                                      'মূল বুকমার্ক থাকবে।',
                                      'Bookmarks are preserved.',
                                    ),
                                  )) {
                                    folders.remove(selected);
                                    selected = null;
                                    await save();
                                  }
                                },
                                icon: const Icon(Icons.delete_outline),
                                label: NooriText(trN(c, 'মুছুন', 'Delete')),
                              ),
                            ],
                          ),
                        NooriText(
                          trN(
                            c,
                            'আয়াত, হাদিস বা দোয়া বুকমার্ক করে পাশের ফোল্ডার বাটন চাপুন।',
                            'Bookmark an ayah, hadith or dua, then use its folder button.',
                          ),
                        ),
                      ],
                    );
                  final e = shown[i - 1];
                  return Card(
                    child: ListTile(
                      onTap: e.open,
                      title: NooriText(e.title),
                      subtitle: NooriText(
                        e.description,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                      ),
                      trailing: IconButton(
                        tooltip: collectionTitle(c),
                        icon: const Icon(Icons.folder_open),
                        onPressed: () => assign(e),
                      ),
                    ),
                  );
                },
              ),
    );
  }
}
