import 'dart:io';
import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:islamic_app/features/home/widgets/noor_daily_ayah.dart';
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
  for (final (day, lang) in [
    (2, 'bn'), (3, 'bn'), (3, 'ar'), (3, 'en'), (3, 'hi'),
    (3, 'ur'), (3, 'id'), (3, 'ms'), (3, 'tr'), (3, 'fr'),
  ]) {
    testWidgets('Ramadan $day preview uses only $lang and opens the full verse', (
      tester,
    ) async {
      final ayah = ramadanAyah(day)!;
      final extra = !['ar', 'bn', 'en'].contains(lang);
      final meaning = switch (lang) {
        'ar' => ayah.arabic,
        'bn' => ayah.meaningBn,
        'en' => ayah.meaningEn,
        _ => ((jsonDecode(utf8.decode(gzip.decode(
          File('assets/data/${lang}_3.json.gz').readAsBytesSync(),
        ))) as Map<String, dynamic>)['text']['2'][ayah.verse - 1][0] as String),
      };
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            if (extra)
              dailyAyahTranslationProvider((lang, ayah.surah, ayah.verse))
                  .overrideWith((ref) async => meaning),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: NoorDailyAyah(
                date: DateTime(2027, 2, 10),
                language: lang,
                ramadanDay: day,
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      final entry = find.byKey(const Key('home_daily_ayah'));
      final card = tester.widget<NoorDailyCard>(entry);
      expect(card.arabic, lang == 'ar' ? ayah.arabic : null);
      expect(card.text, lang == 'ar' ? '' : meaning);
      if (lang == 'bn') expect(card.action, 'পুরোটা দেখুন');
      final preview = tester.widget<Text>(
        find.descendant(of: entry, matching: find.text(meaning)),
      );
      expect(preview.maxLines, 2);
      expect(preview.overflow, TextOverflow.ellipsis);
      if (lang != 'ar') {
        expect(find.descendant(of: entry, matching: find.text(ayah.arabic)),
            findsNothing);
      }
      if (day == 2) {
        await tester.tap(find.text('পুরোটা দেখুন →'));
      } else {
        await tester.tap(entry);
      }
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));
      final detail = find.byKey(const Key('home_special_ayah_detail'));
      expect(detail, findsOneWidget);
      for (final value in {ayah.arabic, meaning}) {
        final full = tester.widget<Text>(
          find.descendant(of: detail, matching: find.text(value)),
        );
        expect(full.maxLines, isNull);
      }
      expect(tester.takeException(), isNull);
    });
  }
}
