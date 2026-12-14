import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_app/features/quran/screens/short_surahs_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'bundled Arabic and Bengali verses have contiguous canonical numbers',
    () async {
      final surahs = await loadShortSurahs();
      expect(surahs, hasLength(26));
      for (final surah in surahs) {
        expect(
          surah.verses.map((verse) => verse.number),
          orderedEquals(
            List<int>.generate(surah.ayahCount, (index) => index + 1),
          ),
        );
        expect(parseQuranVerseKey('${surah.number}:${surah.ayahCount}'), [
          surah.number,
          surah.ayahCount,
        ]);
        expect(
          () => parseQuranVerseKey('${surah.number}:${surah.ayahCount + 1}'),
          throwsFormatException,
        );
      }
    },
  );

  test(
    'share includes canonical reference and true Bengali fallback attribution',
    () {
      final text = buildAyahShareText(
        surahName: 'Surah Al-Kahf',
        surahNumber: 18,
        ayahNumber: 10,
        arabic: 'test text',
        translation: 'বাংলা অনুবাদ',
        useBengaliTranslation: true,
        isEnglish: true,
      );
      expect(text, contains('18:10'));
      expect(text, contains('QuranEnc.com'));
      expect(text, contains('Abu Bakr Muhammad Zakaria'));
      expect(text, isNot(contains('Saheeh International')));
    },
  );

  test(
    'bundled page and Juz divisions cover every canonical ayah once',
    () async {
      for (final isJuz in [true, false]) {
        final locations = <(int, int)>[];
        final max = isJuz ? 30 : 604;
        for (var number = 1; number <= max; number++) {
          locations.addAll(
            await loadQuranDivisionLocations(isJuz: isJuz, number: number),
          );
        }
        expect(locations, hasLength(6236));
        expect(locations.toSet(), hasLength(6236));
        expect(locations.first, (1, 1));
        expect(locations.last, (114, 6));
        await expectLater(
          loadQuranDivisionLocations(isJuz: isJuz, number: max + 1),
          throwsRangeError,
        );
      }
      final juz = await loadQuranDivisionLocations(isJuz: true, number: 1);
      expect(juz.first, (1, 1));
      expect(juz.last, (2, 141));
      final page = await loadQuranDivisionLocations(isJuz: false, number: 604);
      expect(page.first, (112, 1));
      expect(page.last, (114, 6));
    },
  );
}
