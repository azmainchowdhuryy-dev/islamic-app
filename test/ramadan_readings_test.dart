import 'dart:io';
import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_app/features/home/services/ramadan_readings.dart';
import 'package:islamic_app/core/services/content_links.dart';

void main() {
  test(
    '30 unique days match the offline Quran, both translations and app links',
    () {
      final chapters = <String, dynamic>{};
      for (final f in Directory('assets/data').listSync().where(
        (file) =>
            file.path.contains('mushaf_') && file.path.endsWith('.json.gz'),
      )) {
        chapters.addAll(
          jsonDecode(utf8.decode(gzip.decode(File(f.path).readAsBytesSync())))
              as Map<String, dynamic>,
        );
      }
      expect(ramadanAyah(0), isNull);
      expect(ramadanAyah(31), isNull);
      expect(ramadanReadings.length, 30);
      final seen = <String>{};
      for (int i = 1; i <= 30; i++) {
        final a = ramadanAyah(i)!;
        final item = chapters[a.surah.toString()]['verses'][a.verse - 1];
        expect(item['number'], a.verse);
        expect(a.arabic, item['arabic']);
        expect(a.meaningBn, item['translation']);
        expect(a.meaningEn, item['translation_en']);
        expect(a.summaryBn, isNotEmpty);
        expect(a.summaryEn, isNotEmpty);
        final path = 'quran/${a.surah}/${a.verse}';
        expect(seen.add(path), isTrue);
        for (final lang in ['bn', 'en']) {
          expect(readLink(publicLink(path, lang)!), path);
        }
      }
    },
  );
}
