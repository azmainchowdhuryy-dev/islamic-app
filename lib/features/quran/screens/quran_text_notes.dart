part of 'short_surahs_screen.dart';

String buildAyahAudioUrl(int surahNumber, int ayahNumber) {
  final surah = surahNumber.toString().padLeft(3, '0');
  final ayah = ayahNumber.toString().padLeft(3, '0');
  return 'https://verses.quran.foundation/Alafasy/mp3/$surah$ayah.mp3';
}

String buildAyahShareText({
  required String surahName,
  required int ayahNumber,
  int? surahNumber,
  required String arabic,
  required String translation,
  bool isEnglish = false,
  bool isEnglishSummary = false,
  bool useBengaliTranslation = false,
}) {
  final ayahLabel =
      isEnglish
          ? 'Ayah $ayahNumber'
          : 'আয়াত ${toBengaliDigits(ayahNumber.toString())}';
  final verseRef = surahNumber == null ? '' : ' ($surahNumber:$ayahNumber)';
  final meaningLabel =
      useBengaliTranslation
          ? 'Bengali meaning'
          : isEnglishSummary
          ? 'Concise English meaning'
          : isEnglish
          ? 'English meaning'
          : 'বাংলা অর্থ';
  final attribution =
      useBengaliTranslation
          ? 'Bengali translation: Dr. Abu Bakr Muhammad Zakaria, QuranEnc.com'
          : isEnglishSummary
          ? 'Meaning: Noori daily ayah summary'
          : isEnglish
          ? 'Translation: Saheeh International, Noor International Center, QuranEnc.com (version 1.1.2)'
          : 'অনুবাদ: ড. আবূ বকর মুহাম্মাদ যাকারিয়া, QuranEnc.com (সংস্করণ 1.1.1)';
  return '$surahName | $ayahLabel$verseRef\n$arabic\n\n$meaningLabel: $translation\n\n$attribution\n${isEnglish ? 'Shared via' : 'শেয়ার করা হয়েছে'}: ${isEnglish ? 'Noori: Quran & Prayer Times' : 'নূরী: কুরআন ও নামাজের সময়'}';
}

String toBengaliDigits(String value) {
  const digits = <String>['০', '১', '২', '৩', '৪', '৫', '৬', '৭', '৮', '৯'];
  return value.replaceAllMapped(RegExp(r'[0-9]'), (match) {
    return digits[int.parse(match.group(0)!)];
  });
}

/// A continuous excerpt from the published note. If no complete sentence
/// fits, offer the original without producing a misleading partial sentence.
String buildShortTafsir(String note, {int maxLength = 190}) {
  var text = note.replaceAll(RegExp(r'<[^>]*>'), ' ').trim();
  if (text.isEmpty || maxLength <= 0) return '';
  // Some surahs have separately numbered introductions followed by a
  // fresh set of verse footnotes. Pick the latter (for example 2:1).
  final marker =
      RegExp(r'(?:^|\n)\s*\[[১1]\]\s*').allMatches(text).lastOrNull ??
      RegExp(r'(?:^|\n)\s*\[[০-৯0-9]+\]\s*').firstMatch(text);
  if (marker != null) text = text.substring(marker.end);
  text =
      text
          .split(RegExp(r'\n\s*\[[০-৯0-9]+\]'))
          .first
          .replaceAll(RegExp(r'\s+'), ' ')
          .trim();
  if (text.length <= maxLength) return text;
  var end = 0;
  for (final match in RegExp(r'''[।!?.]["'’”)]*(?=\s|$)''').allMatches(text)) {
    if (match.end > maxLength) break;
    if (match[0] == '.' &&
        RegExp(
          r'\b(?:Dr|Mr|Ms|Mrs|e\.g|i\.e|cf|vs|vol|No|[A-Z])$',
        ).hasMatch(text.substring(0, match.start)))
      continue;
    end = match.end;
    if (end >= 90) break;
  }
  return text.substring(0, end).trim();
}

String _label(BuildContext context, String en) =>
    uiLabel(Localizations.localeOf(context).languageCode, en);
void _sources(BuildContext context) => Navigator.of(
  context,
).push<void>(MaterialPageRoute(builder: (_) => const QuranSources()));

List<TextSpan> buildTranslationNoteSpans(String note, TextStyle? baseStyle) {
  final spans = <TextSpan>[];
  final tagPattern = RegExp(r'<(/?)b>');
  var cursor = 0;
  var isBold = false;

  for (final match in tagPattern.allMatches(note)) {
    if (match.start > cursor) {
      spans.add(
        TextSpan(
          text: note.substring(cursor, match.start),
          style:
              isBold
                  ? baseStyle?.copyWith(fontWeight: FontWeight.bold)
                  : baseStyle,
        ),
      );
    }
    isBold = match.group(1) != '/';
    cursor = match.end;
  }

  if (cursor < note.length) {
    spans.add(
      TextSpan(
        text: note.substring(cursor),
        style:
            isBold
                ? baseStyle?.copyWith(fontWeight: FontWeight.bold)
                : baseStyle,
      ),
    );
  }
  return spans;
}
