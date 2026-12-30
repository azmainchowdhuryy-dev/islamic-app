import 'related_reading.dart';
import '../../../core/localization/noori_labels.dart';
import '../../../shared/widgets/content_actions.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:islamic_app/shared/widgets/noori_text.dart';

import '../../../core/localization/app_strings.dart';
import '../../../shared/widgets/noor_emerald_style.dart';
import '../models/hadith.dart';

/// Shows the exact hadith selected by the library or a Home card.
class HadithDetailScreen extends ConsumerWidget {
  const HadithDetailScreen({super.key, required this.hadith});

  final Hadith hadith;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = ref.watch(stringsProvider);
    return Scaffold(
      key: const Key('hadith_detail_screen'),
      backgroundColor: noorEmerald,
      appBar: noorAppBar(title: strings.t('hadith')),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [_hadithCard(context, strings, strings.lang)],
      ),
    );
  }

  Widget _hadithCard(BuildContext context, AppStrings strings, String lang) {
    final theme = Theme.of(context);
    return DecoratedBox(
      decoration: noorPanel(selected: true),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: UiCaption(
                    lang == 'bn' ? hadith.category : hadith.categoryEn,
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: noorGold,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                if (hadith.grade.isNotEmpty)
                  NooriText(
                    hadith.grade,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: noorIvory.withValues(alpha: .8),
                    ),
                  ),
              ],
            ),
            if (hadith.arabicText.isNotEmpty) ...[
              const SizedBox(height: 14),
              if (hadith.id == 'bukhari-1' ||
                  hadith.id.startsWith('noor-special-'))
                UiCaption(
                  lang == 'bn'
                      ? 'আরবি বর্ণনার অংশ'
                      : 'Excerpt from the Arabic narration',
                  style: theme.textTheme.labelSmall?.copyWith(color: noorGold),
                ),
              Directionality(
                textDirection: TextDirection.rtl,
                child: NooriText(
                  hadith.arabicText,
                  textAlign: TextAlign.right,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    height: 1.8,
                    color: noorIvory,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 14),
            UiCaption(
              hadith.translationSource.contains('সংক্ষিপ্ত')
                  ? (lang == 'bn'
                      ? 'সংক্ষিপ্ত বাংলা ভাবার্থ'
                      : 'Concise meaning')
                  : (lang == 'bn' ? 'বাংলা অর্থ' : 'English meaning'),
              style: theme.textTheme.labelLarge?.copyWith(
                color: noorGold,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 5),
            NooriText(
              lang == 'bn'
                  ? hadith.banglaTranslation
                  : hadith.englishTranslation,
              style: theme.textTheme.bodyLarge?.copyWith(
                height: 1.6,
                color: noorIvory,
              ),
            ),
            if (hadith.narrator.isNotEmpty) ...[
              const SizedBox(height: 12),
              NooriText(
                hadith.narrator,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: noorIvory.withValues(alpha: .8),
                ),
              ),
            ],
            const Divider(color: Color(0x62FFD879), height: 24),
            NooriText(
              '${strings.t('source')}: ${hadith.source}  •  '
              '${strings.t('reference')}: ${hadith.reference}',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: noorGold,
                fontWeight: FontWeight.w700,
              ),
            ),
            RelatedReading(hadith.id,lang),
            SourceLinks(evidence: hadith.verifiedBy, lang: lang),
            SourceActions(
              lang == 'bn' ? 'হাদিস · ভাবার্থ' : 'Hadith · Meaning',
              hadith.arabicText,
              lang == 'bn'
                  ? hadith.banglaTranslation
                  : hadith.englishTranslation,
              '${hadith.source} · ${hadith.reference}',
              path: 'hadith/${hadith.id}',
            ),
          ],
        ),
      ),
    );
  }
}

/// Open only publisher links from the packaged source metadata.
class SourceLinks extends StatelessWidget {
  const SourceLinks({super.key, required this.evidence, required this.lang});
  final String evidence;
  final String lang;
  static Set<String> urls(String note) =>
      RegExp(r'https://(?:sunnah|quran)\.com/[a-zA-Z0-9_./:-]+')
          .allMatches(note)
          .map((m) => m.group(0)!.replaceFirst(RegExp(r'\.$'), ''))
          .toSet();
  @override
  Widget build(BuildContext context) {
    final sources = urls(evidence);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final link in sources)
          TextButton.icon(
            onPressed: () async {
              try {
                if (await launchUrl(
                  Uri.parse(link),
                  mode: LaunchMode.externalApplication,
                ))
                  return;
              } catch (_) {}
              if (context.mounted)
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(SnackBar(content: NooriText(link)));
            },
            icon: const Icon(Icons.open_in_new, size: 18, color: noorGold),
            label: NooriText(
              '${uiLabel(lang, "Open source")} · ${link.substring(8)}',
              style: const TextStyle(
                color: noorIvory,
                decoration: TextDecoration.underline,
              ),
            ),
          ),
      ],
    );
  }
}
