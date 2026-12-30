import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/localization/noori_labels.dart';
import '../../../shared/widgets/noor_emerald_style.dart';
import '../../../shared/widgets/noori_text.dart';
import '../../quran/screens/short_surahs_screen.dart'
    show loadExtraMeanings, translationCredit, openAyahN;

// A supplication may be an excerpt. Display the cited verses in full, without
// substituting the full verse for the excerpt in a quotation or share card.
const duaVerses = <String, (int, int, int)>{
  'quran-2-255-adhkar': (2, 255, 255),
  'quran-112-adhkar': (112, 1, 4),
  'quran-113-adhkar': (113, 1, 5),
  'quran-114-adhkar': (114, 1, 6),
  'quran-59-22-24-adhkar': (59, 22, 24),
  'quran-2-285-286-night': (2, 285, 286),
  'quran-2-201': (2, 201, 201),
  'quran-3-8': (3, 8, 8),
  'quran-17-24': (17, 24, 24),
  'quran-20-114': (20, 114, 114),
  'quran-25-74': (25, 74, 74),
  'quran-2-127': (2, 127, 127),
  'quran-2-128': (2, 128, 128),
  'quran-2-129': (2, 129, 129),
  'quran-2-250': (2, 250, 250),
  'quran-2-286': (2, 286, 286),
  'quran-3-16': (3, 16, 16),
  'quran-3-38': (3, 38, 38),
  'quran-3-53': (3, 53, 53),
  'quran-3-147': (3, 147, 147),
  'quran-3-193': (3, 193, 193),
  'quran-3-194': (3, 194, 194),
  'quran-7-23': (7, 23, 23),
  'quran-7-47': (7, 47, 47),
  'quran-7-126': (7, 126, 126),
  'quran-10-85-86': (10, 85, 86),
  'quran-14-40': (14, 40, 40),
  'quran-14-41': (14, 41, 41),
  'quran-18-10': (18, 10, 10),
  'quran-20-25-28': (20, 25, 28),
  'quran-23-97-98': (23, 97, 98),
  'quran-25-65': (25, 65, 65),
  'quran-27-19': (27, 19, 19),
  'quran-28-24': (28, 24, 24),
  'quran-59-10': (59, 10, 10),
  'quran-66-8': (66, 8, 8),
  'quran-1-6': (1, 6, 6),
  'quran-2-126': (2, 126, 126),
  'quran-2-260': (2, 260, 260),
  'quran-3-26-27': (3, 26, 27),
  'quran-3-191-192': (3, 191, 192),
  'quran-4-75': (4, 75, 75),
  'quran-5-83': (5, 83, 83),
  'quran-7-89': (7, 89, 89),
  'quran-7-151': (7, 151, 151),
  'quran-7-155-156': (7, 155, 156),
  'quran-9-129': (9, 129, 129),
  'quran-11-45': (11, 45, 45),
  'quran-11-47': (11, 47, 47),
  'quran-12-33': (12, 33, 33),
  'quran-12-101': (12, 101, 101),
  'quran-14-35': (14, 35, 35),
  'quran-17-80': (17, 80, 80),
  'quran-19-4-6': (19, 4, 6),
  'quran-20-45': (20, 45, 45),
  'quran-21-83': (21, 83, 83),
  'quran-21-87': (21, 87, 87),
  'quran-21-89': (21, 89, 89),
  'quran-23-93-94': (23, 93, 94),
  'quran-23-109': (23, 109, 109),
  'quran-23-118': (23, 118, 118),
  'quran-26-83-89': (26, 83, 89),
  'quran-28-16': (28, 16, 16),
  'quran-29-30': (29, 30, 30),
  'quran-37-100': (37, 100, 100),
  'quran-38-35': (38, 35, 35),
  'quran-39-46': (39, 46, 46),
  'quran-40-7-9': (40, 7, 9),
  'quran-43-13-14': (43, 13, 14),
  'quran-44-12': (44, 12, 12),
  'quran-46-15': (46, 15, 15),
  'quran-60-4-5': (60, 4, 5),
  'quran-66-11': (66, 11, 11),
  'quran-71-28': (71, 28, 28),
  'quran-113-1-5': (113, 1, 5),
  'quran-114-1-6': (114, 1, 6),
  'morning-quran-112': (112, 1, 4),
  'morning-quran-113': (113, 1, 5),
  'morning-quran-114': (114, 1, 6),
};

// Arabic concordance with HadeethEnc. These are related narrations, not
// blanket equivalence of editions. Open the publisher's current translation.
const relatedNarrations = <String, (int, Set<String>)>{
  'bukhari-1': (4560, {'ms', 'id', 'tr', 'fr'}),
  'muslim-2699a': (4801, {'ms', 'id', 'tr', 'fr'}),
  'bukhari-6114': (5351, {'id', 'tr', 'fr'}),
  'muslim-2588': (5512, {'id', 'tr', 'fr'}),
  'bukhari-2989': (4568, {'ms', 'id', 'tr', 'fr'}),
  'bukhari-5017': (65060, {'ms', 'id', 'tr', 'fr'}),
  'bukhari-6412': (5449, {'id', 'tr'}),
  'nawawi-02': (4563, {'ms', 'id', 'tr', 'fr'}),
  'nawawi-05': (66514, {'ms', 'id', 'tr', 'fr'}),
  'nawawi-09': (4725, {'id', 'tr', 'fr'}),
  'nawawi-12': (65255, {'ms', 'id', 'tr', 'fr'}),
  'nawawi-18': (4302, {'id', 'tr', 'fr'}),
  'nawawi-22': (66525, {'ms', 'id', 'tr', 'fr'}),
  'nawawi-24': (4810, {'ms', 'id', 'tr', 'fr'}),
  'nawawi-31': (4307, {'ms', 'id', 'tr', 'fr'}),
  'nawawi-34': (65001, {'ms', 'id', 'tr', 'fr'}),
  'bukhari-10': (10101, {'id', 'tr'}),
  'bukhari-35': (4202, {'id', 'tr', 'fr'}),
  'bukhari-39': (5795, {'id', 'tr'}),
  'bukhari-69': (5866, {'id', 'tr', 'fr'}),
  'bukhari-71': (5518, {'id', 'tr', 'fr'}),
  'bukhari-2996': (3553, {'ms', 'id', 'tr', 'fr'}),
  'bukhari-5353': (3135, {'id', 'tr'}),
  'bukhari-6014': (4965, {'id', 'tr', 'fr'}),
  'bukhari-6064': (5332, {'id', 'tr'}),
  'bukhari-6094': (5504, {'id', 'tr'}),
  'bukhari-6307': (4808, {'id', 'tr', 'fr'}),
  'bukhari-6320': (6034, {'id', 'tr', 'fr'}),
  'bukhari-6322': (3150, {'id', 'tr', 'fr'}),
  'bukhari-6410': (10416, {'id', 'tr', 'fr'}),
  'bukhari-dua-6316': (11300, {'id', 'tr', 'fr'}),
  'bukhari-dua-6322': (3150, {'id', 'tr', 'fr'}),
  'bukhari-dua-6330': (65102, {'id', 'tr', 'fr'}),
  'bukhari-dua-6346': (5141, {'id', 'tr'}),
  'deenone-91': (5508, {'id', 'tr'}),
  'morning-abu-dawud-5088': (6093, {'id', 'tr'}),
};
Uri? narrationLink(String id, String lang) {
  final match = relatedNarrations[id];
  if (match == null || !match.$2.contains(lang)) return null;
  return Uri.https('hadeethenc.com', '/$lang/browse/hadith/${match.$1}');
}

final _chapter = FutureProvider.autoDispose
    .family<List<(String, String)>, (String, int)>((ref, key) async {
      final values = await loadExtraMeanings(key.$1, [key.$2]);
      return values[key.$2]!;
    });

class RelatedReading extends ConsumerWidget {
  const RelatedReading(this.id, this.lang, {super.key});
  final String id, lang;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final index = extensionLocales.indexOf(lang);
    if (index < 0) return const SizedBox.shrink();
    final verse = duaVerses[id];
    if (verse == null) {
      final url = narrationLink(id, lang);
      if (url == null) return const SizedBox.shrink();
      final caption =
          const [
            'Riwayat terkait',
            'Riwayat berkaitan',
            'İlgili rivayet',
            'Récit associé',
          ][index];
      return TextButton.icon(
        icon: const Icon(Icons.open_in_new, size: 17, color: noorGold),
        label: NooriText(
          '$caption · HadeethEnc.com',
          style: const TextStyle(color: noorGold),
        ),
        onPressed: () async {
          try {
            if (await launchUrl(url, mode: LaunchMode.externalApplication)) {
              return;
            }
          } catch (_) {}
          if (context.mounted) {
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(SnackBar(content: SelectableText('$url')));
          }
        },
      );
    }
    final (chapter, start, end) = verse;
    final citation = '$chapter:$start${start == end ? '' : '–$end'}';
    final label =
        const [
          'Terjemahan ayat lengkap',
          'Terjemahan ayat penuh',
          'Ayetlerin tam meali',
          'Traduction intégrale des versets',
        ][index];
    return ExpansionTile(
      key: ValueKey('verse-context-$lang-$id'),
      tilePadding: EdgeInsets.zero,
      iconColor: noorGold,
      collapsedIconColor: noorGold,
      title: NooriText(
        '$label · $citation',
        style: const TextStyle(color: noorGold, fontWeight: FontWeight.w600),
      ),
      children: [
        Consumer(
          builder: (context, ref, child) {
            final key = (lang, chapter);
            return ref
                .watch(_chapter(key))
                .when(
                  loading: () => const LinearProgressIndicator(),
                  error:
                      (_, __) => TextButton(
                        onPressed: () => ref.invalidate(_chapter(key)),
                        child: NooriText(
                          extraLabel(
                            lang,
                            'Offline text unavailable. Update Noori.',
                          ),
                        ),
                      ),
                  data:
                      (rows) => Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (int i = start; i <= end; i++) ...[
                            NooriText(
                              '$chapter:$i',
                              style: const TextStyle(color: noorGold),
                            ),
                            NooriText(
                              rows[i - 1].$1,
                              style: const TextStyle(
                                color: noorIvory,
                                height: 1.55,
                              ),
                            ),
                            if (rows[i - 1].$2.isNotEmpty)
                              NooriText(
                                rows[i - 1].$2,
                                style: const TextStyle(
                                  color: noorIvory,
                                  fontSize: 13,
                                ),
                              ),
                            const SizedBox(height: 8),
                          ],
                          TextButton(
                            onPressed: () => openAyahN(context, chapter, start),
                            child: NooriText(
                              translationCredit(lang),
                              style: const TextStyle(color: noorGold),
                            ),
                          ),
                        ],
                      ),
                );
          },
        ),
      ],
    );
  }
}
