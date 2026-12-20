import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_app/features/quran/screens/short_surahs_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'Public reader and both translations cover every ayah and every division',
    () async {
      final expected = <(int, int)>[];
      for (var i = 1; i <= 114; i++) {
        final chapter = await loadSurahByNumber(i);
        expect(chapter.number, i);
        final english = await loadEnglishTranslationForSurah(chapter);
        expect(english.number, i);
        expect(english.verses.length, chapter.ayahCount);
        for (var j = 0; j < chapter.verses.length; j++) {
          final v = chapter.verses[j];
          expect(v.number, j + 1);
          expect(v.arabic.trim(), isNotEmpty);
          expect(v.translation.trim(), isNotEmpty);
          expect(english.verses[j].translationEn?.trim(), isNotEmpty);
          expected.add((i, j + 1));
        }
      }
      expect(expected.length, 6236);
      for (final juz in [true, false]) {
        final read = <(int, int)>[];
        for (var i = 1; i <= (juz ? 30 : 604); i++) {
          final section = await loadQuranDivisionLocations(
            isJuz: juz,
            number: i,
          );
          expect(section, isNotEmpty);
          read.addAll(section);
        }
        expect(read, orderedEquals(expected));
      }
      await downloadAllSurahsForOffline(includeEnglish: true);
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );

  test(
    'Every offline package is readable, with no missing or duplicate chapters',
    () {
      final chapters = <int>[];
      for (final file in Directory(
        'assets/data',
      ).listSync().whereType<File>().where(
        (f) => f.path.endsWith('.json.gz') && f.path.contains('mushaf_'),
      )) {
        final data =
            jsonDecode(utf8.decode(gzip.decode(file.readAsBytesSync()))) as Map;
        chapters.addAll(data.keys.map((key) => int.parse(key as String)));
      }
      expect(chapters..sort(), List.generate(114, (i) => i + 1));
    },
  );
}
