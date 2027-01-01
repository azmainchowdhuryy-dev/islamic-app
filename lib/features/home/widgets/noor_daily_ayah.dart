import '../services/ramadan_readings.dart';
import '../../../core/localization/noori_labels.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:islamic_app/shared/widgets/noori_text.dart';

import '../../../core/localization/bn_digits.dart';
import '../../../shared/widgets/companion.dart';
import '../../quran/screens/short_surahs_screen.dart';
import '../../../shared/widgets/noor_emerald_style.dart';
import '../services/special_day_reading.dart';

// UI labels only; the verse text stays exactly as in the Quran corpus.
String _readFullAyah(String language) => switch (language) {
  'bn' => 'পুরোটা দেখুন',
  'hi' => 'पूरी आयत पढ़ें',
  'ur' => 'پوری آیت پڑھیں',
  'ar' => 'اقرأ الآية كاملة',
  'id' => 'Baca lengkap',
  'ms' => 'Baca penuh',
  'tr' => 'Tamamını oku',
  'fr' => 'Lire en entier',
  _ => 'Read full verse',
};

const _rotation = <(int, int, String)>[
  (94, 6, 'Indeed, with hardship comes ease.'),
  (93, 5, 'Your Lord will surely give you, and you will be pleased.'),
  (97, 3, 'The Night of Decree is better than a thousand months.'),
  (95, 4, 'We created humankind in the finest form.'),
  (93, 11, 'And speak of the blessings of your Lord.'),
  (112, 1, 'Say: He is Allah, the One.'),
  (108, 1, 'Indeed, We have granted you abundant goodness.'),
];

(int, int, String) _reference(DateTime date) =>
    _rotation[DateTime.utc(
          date.year,
          date.month,
          date.day,
        ).difference(DateTime.utc(2026)).inDays %
        _rotation.length];

// Load from the same bundled Quran data as the reader, scoped to this app.
final dailyAyahChaptersProvider = FutureProvider<List<ShortSurah>>(
  (ref) => loadShortSurahs(),
);

final dailyAyahTranslationProvider = FutureProvider.autoDispose
    .family<String, (String, int, int)>((ref, key) async {
      final (language, chapter, verse) = key;
      if (language == 'en') {
        final surah = await loadEnglishTranslationForSurah(
          await loadSurahByNumber(chapter),
        );
        final meaning = surah.verses[verse - 1].translationEn;
        if (meaning == null || meaning.isEmpty) {
          throw const FormatException('English translation unavailable');
        }
        return meaning;
      }
      final meanings = await loadExtraMeanings(language, [chapter]);
      return meanings[chapter]![verse - 1].$1;
    });

class NoorDailyAyah extends ConsumerWidget {
  const NoorDailyAyah({
    super.key,
    required this.date,
    required this.language,
    this.specialDay,
    this.ramadanDay,
  });

  final DateTime date;
  final String language;
  final SpecialDayReading? specialDay;
  final int? ramadanDay;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    String? meaningFor(int surah, int ayah) =>
        translationSources.containsKey(language)
            ? ref.watch(dailyAyahTranslationProvider((language, surah, ayah))).valueOrNull
            : null;
    final showArabic = language == 'ar';
    final campaign = ramadanAyah(ramadanDay ?? 0);
    final day = campaign == null ? specialDay : SpecialDayReading.ramadan;
    final specialVerse = campaign ?? day?.ayah;
    if (day != null && specialVerse != null) {
      final bn = language == 'bn';
      final heading =
          campaign == null
              ? day.label(language)
              : '${day.label(language)} ${localizeDigits(ramadanDay.toString(), language)}';
      final citation = localizeDigits(
        '${specialVerse.surah}:${specialVerse.verse}',
        language,
      );
      final translated = meaningFor(specialVerse.surah, specialVerse.verse);
      final source =
          bn ? '${specialVerse.nameBn} · $citation' : 'Quran · $citation';
      return NoorDailyCard(
        key: const Key('home_daily_ayah'),
        illustration: 'assets/images/noor_home_ayah_lantern.webp',
        title:
            '${bn ? 'আজকের আয়াত' : extraLabel(language, 'Daily Ayah')} · $heading',
        text: showArabic
            ? ''
            : bn
                ? specialVerse.meaningBn
                : language == 'en'
                    ? specialVerse.meaningEn
                    : translated ?? '',
        arabic: showArabic ? specialVerse.arabic : null,
        previewMaxLines: 2,
        source: source,
        action: _readFullAyah(language),
        onOpen:
            () => Navigator.of(context).push<void>(
              MaterialPageRoute<void>(
                builder:
                    (_) => _SpecialAyahScreen(
                      ayah: specialVerse,
                      translated: translated,
                      day: day,
                      language: language,
                      source: source,
                    ),
              ),
            ),
      );
    }
    final chapters = ref.watch(dailyAyahChaptersProvider).valueOrNull;
    if (chapters == null) return const SizedBox.shrink();
    final bn = language == 'bn';
    final (surah, ayah, meaning) = _reference(date);
    final chapter = chapters.firstWhere((item) => item.number == surah);
    final verse = chapter.verses.firstWhere((item) => item.number == ayah);
    final citation = localizeDigits('$surah:$ayah', language);
    final english = language == 'en'
        ? verse.translationEn ??
            ref.watch(dailyAyahTranslationProvider((language, surah, ayah))).valueOrNull
        : null;
    return NoorDailyCard(
      key: const Key('home_daily_ayah'),
      illustration: 'assets/images/noor_home_ayah_lantern.webp',
      title: bn ? 'আজকের আয়াত' : extraLabel(language, 'Daily Ayah'),
      text: showArabic
          ? ''
          : bn
              ? verse.translation
              : language == 'en'
                  ? english ?? ''
                  : meaningFor(surah, ayah) ?? '',
      arabic: showArabic ? verse.arabic : null,
      previewMaxLines: 2,
      source: bn ? '${chapter.nameBn} · $citation' : 'Quran · $citation',
      action: _readFullAyah(language),
      onOpen: () {
        Navigator.of(context).push<void>(
          MaterialPageRoute<void>(
            builder:
                (_) => ShortSurahDetailScreen(
                  surah: chapter,
                  initialAyah: ayah,
                  initialAyahEnglishSummary: meaning,
                ),
          ),
        );
      },
    );
  }
}

class _SpecialAyahScreen extends ConsumerWidget {
  const _SpecialAyahScreen({
    required this.ayah,
    required this.translated,
    required this.day,
    required this.language,
    required this.source,
  });
  final SpecialAyah ayah;
  final String? translated;
  final SpecialDayReading day;
  final String language, source;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bn = language == 'bn';
    final selectedMeaning = translationSources.containsKey(language)
        ? ref.watch(dailyAyahTranslationProvider((language, ayah.surah, ayah.verse))).valueOrNull ?? translated
        : null;
    return Scaffold(
      key: const Key('home_special_ayah_detail'),
      appBar: noorAppBar(
        title: day.label(language),
        actions: [
          IconButton(
            tooltip: reportLabel(context),
            icon: const Icon(Icons.flag_outlined),
            onPressed:
                () => reportN(context, 'Quran ${ayah.surah}:${ayah.verse}'),
          ),
        ],
      ),
      backgroundColor: noorEmerald,
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          DecoratedBox(
            decoration: noorPanel(selected: true),
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  NooriText(
                    source,
                    style: const TextStyle(color: noorGold, fontSize: 15),
                  ),
                  const SizedBox(height: 14),
                  NooriText(
                    ayah.arabic,
                    textDirection: TextDirection.rtl,
                    style: const TextStyle(
                      color: noorIvory,
                      fontSize: 25,
                      height: 1.8,
                    ),
                  ),
                  if (language != 'ar') ...[
                    const SizedBox(height: 16),
                    NooriText(
                      bn ? 'অর্থ' : extraLabel(language, 'Meaning'),
                      style: const TextStyle(color: noorGold, fontSize: 15),
                    ),
                    const SizedBox(height: 7),
                    if (translationSources.containsKey(language))
                      TextButton.icon(
                        onPressed:
                            () => openAyahN(context, ayah.surah, ayah.verse),
                        icon: const Icon(Icons.menu_book, color: noorGold),
                        label: NooriText(
                          translationCredit(language),
                          style: const TextStyle(color: noorGold),
                        ),
                      ),
                    NooriText(
                      bn ? ayah.meaningBn : language == 'en' ? ayah.meaningEn : selectedMeaning ?? '',
                      style: const TextStyle(
                        color: noorIvory,
                        fontSize: 17,
                        height: 1.6,
                      ),
                    ),
                  ],
                  if (day == SpecialDayReading.ramadan) ...[
                    const Divider(height: 28),
                    NooriText(
                      bn ? 'প্রেক্ষাপট' : 'Context',
                      style: const TextStyle(color: noorGold),
                    ),
                    NooriText(
                      bn ? ayah.summaryBn : ayah.summaryEn,
                      style: const TextStyle(color: noorIvory, height: 1.6),
                    ),
                    TextButton(
                      onPressed:
                          () => openAyahN(context, ayah.surah, ayah.verse),
                      child: NooriText(bn ? 'কুরআনে পড়ুন' : 'Read in Quran'),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class NoorDailyCard extends StatelessWidget {
  const NoorDailyCard({
    super.key,
    required this.title,
    required this.text,
    required this.source,
    required this.action,
    required this.onOpen,
    this.arabic,
    this.illustration,
    this.previewMaxLines,
  });
  final String title, text, source, action;
  final int? previewMaxLines;
  final String? arabic;
  final String? illustration;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    const gold = Color(0xFFFFDB83);
    const ivory = Color(0xFFFFF7E2);
    final radius = BorderRadius.circular(18);
    return Material(
      color: const Color(0xFF07372B),
      shape: RoundedRectangleBorder(borderRadius: radius),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        // The entire card has one accessible reading action, including the
        // visual link at the top. This keeps the header compact.
        onTap: onOpen,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final enlarged = MediaQuery.textScalerOf(context).scale(14) > 17;
            final illustrated =
                illustration != null &&
                constraints.maxWidth >= 275 &&
                !enlarged;
            return Stack(
              children: [
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        stops: [0, .2, .74, 1],
                        colors: [
                          Color(0xFF15563C),
                          Color(0xFF0B392B),
                          Color(0xFF094331),
                          Color(0xFF0B5138),
                        ],
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: 9,
                  right: 0,
                  bottom: 0,
                  width: constraints.maxWidth * (illustrated ? .43 : .48),
                  child: ShaderMask(
                    blendMode: BlendMode.dstIn,
                    shaderCallback:
                        (bounds) => const LinearGradient(
                          stops: [0, .45, 1],
                          colors: [
                            Colors.transparent,
                            Color(0xCCFFFFFF),
                            Colors.white,
                          ],
                        ).createShader(bounds),
                    child: Image.asset(
                      'assets/images/noor_emerald_mosque.webp',
                      fit: BoxFit.cover,
                      alignment: Alignment.centerRight,
                      excludeFromSemantics: true,
                    ),
                  ),
                ),
                if (illustrated) ...[
                  Positioned(
                    left: 0,
                    bottom: 0,
                    width: 83,
                    height: 76,
                    child: const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: RadialGradient(
                          center: Alignment(-.44, .57),
                          radius: .73,
                          colors: [
                            Color(0xA8EBAB36),
                            Color(0x208AC85D),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: 0,
                    left: 1,
                    child: Image.asset(
                      illustration!,
                      opacity: AlwaysStoppedAnimation(
                        illustration!.contains('hadith') ? 0.48 : 1.0,
                      ),
                      width: 66,
                      height: 76,
                      fit: BoxFit.contain,
                      excludeFromSemantics: true,
                    ),
                  ),
                ],
                // Keep body copy legible on the art, and pick out the crescent
                // and silhouette at the right rather than tinting all pixels.
                Positioned.fill(
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          stops: const [0, .2, .72, 1],
                          colors: [
                            const Color(0xE6073125),
                            const Color(0x74062820),
                            Color(illustrated ? 0x3F062820 : 0x97062820),
                            const Color(0x06062820),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(13, 10, 13, 12),
                  child: Column(
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Padding(
                            padding: EdgeInsets.only(top: 1),
                            child: Icon(
                              Icons.menu_book_rounded,
                              color: gold,
                              size: 19,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: UiCaption(
                              title,
                              style: const TextStyle(
                                color: gold,
                                fontWeight: FontWeight.w800,
                                fontSize: 16,
                              ),
                            ),
                          ),
                          const SizedBox(width: 5),
                          ConstrainedBox(
                            constraints: BoxConstraints(
                              maxWidth: constraints.maxWidth * .35,
                            ),
                            child: UiCaption(
                              '$action →',
                              textAlign: TextAlign.end,
                              style: const TextStyle(
                                color: gold,
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 7),
                      Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: illustrated ? 28 : 5,
                        ),
                        child: Column(
                          children: [
                            if (arabic case final String line)
                              NooriText(
                                line,
                                maxLines: previewMaxLines,
                                overflow: previewMaxLines == null
                                    ? null
                                    : TextOverflow.ellipsis,
                                textDirection: TextDirection.rtl,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: ivory,
                                  fontSize: 21,
                                  height: 1.42,
                                  shadows: [
                                    Shadow(
                                      blurRadius: 7,
                                      color: Color(0xFF052217),
                                    ),
                                  ],
                                ),
                              ),
                            if (text.isNotEmpty)
                              NooriText(
                                text,
                                maxLines: previewMaxLines,
                                overflow: previewMaxLines == null
                                    ? null
                                    : TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  color: ivory,
                                  fontSize: 14,
                                  height: 1.36,
                                  shadows: [
                                    Shadow(
                                      blurRadius: 7,
                                      color: Color(0xFF052217),
                                    ),
                                  ],
                                ),
                              ),
                            const SizedBox(height: 5),
                            DecoratedBox(
                              decoration: BoxDecoration(
                                border: Border.all(
                                  color: const Color(0xB3FCD578),
                                ),
                                borderRadius: BorderRadius.circular(14),
                                gradient: const LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Color(0xFF175438),
                                    Color(0xFF062921),
                                  ],
                                ),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Color(0x78061F17),
                                    blurRadius: 5,
                                  ),
                                ],
                              ),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                child: NooriText(
                                  source,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    color: gold,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                // Paint the frame above the artwork so all four edges remain visible.
                Positioned.fill(
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: radius,
                        border: Border.all(
                          color: const Color(0xFFDCB45E),
                          width: 1.3,
                        ),
                      ),
                    ),
                  ),
                ),
                Positioned.fill(
                  left: 4,
                  top: 4,
                  right: 4,
                  bottom: 4,
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: const Color(0x55E2BE70),
                          width: .7,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
