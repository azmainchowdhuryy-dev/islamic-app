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
                  child: NooriText(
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
                NooriText(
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
            NooriText(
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
            const SizedBox(height: 4),
            NooriText(
              '${strings.t('source')}: ${hadith.source}  •  '
              '${strings.t('reference')}: ${hadith.reference}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: noorIvory.withValues(alpha: .8),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
