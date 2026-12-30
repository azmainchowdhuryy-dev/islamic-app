import 'package:islamic_app/features/worship_guide/guide_content.dart';
import 'package:islamic_app/features/worship_guide/guide_languages.dart';
import 'dart:io';
import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_app/core/localization/name_glosses.dart';
import 'package:islamic_app/core/localization/noori_labels.dart';
import 'package:islamic_app/features/hadith/screens/related_reading.dart';
import 'package:islamic_app/features/quran/screens/short_surahs_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('The full editorial guide has all four translations and references', () {
    for (final guide in WorshipGuide.values) {
      for (final e in guide.entries) {
        expect(e.$5, isNotEmpty);
        for (final lang in extensionLocales) {
          for (final value in [e.$2, e.$4]) {
            expect(guideCopy(lang, value), isNot(value));
            expect(guideCopy(lang, value).trim(), isNotEmpty);
          }
        }
      }
    }
  });
  final duas =
      jsonDecode(File('assets/data/dua.json').readAsStringSync()) as List;
  final hadith =
      jsonDecode(File('assets/data/hadith.json').readAsStringSync()) as List;
  test('Name glosses keep every number, including both Al-Majid entries', () {
    expect(nameGlosses.length, 99);
    for (final lang in extensionLocales) {
      for (int i = 1; i <= 99; i++) {
        expect(nameGloss(i, lang)!.trim(), isNotEmpty);
      }
      expect(nameGloss(49, lang), isNot(nameGloss(66, lang)));
    }
    expect(nameGloss(1, 'bn'), isNull);
  });
  test(
    'Only matching narration IDs and explicitly available languages link out',
    () {
      final ids = [...duas, ...hadith].map((x) => x['id']).toSet();
      for (final entry in relatedNarrations.entries) {
        expect(ids.contains(entry.key), isTrue);
        for (final lang in extensionLocales) {
          final uri = narrationLink(entry.key, lang);
          if (entry.value.$2.contains(lang)) {
            expect(
              uri.toString(),
              'https://hadeethenc.com/$lang/browse/hadith/${entry.value.$1}',
            );
          } else {
            expect(uri, isNull);
          }
        }
      }
      expect(narrationLink('unknown', 'fr'), isNull);
      expect(narrationLink('bukhari-1', '../fr'), isNull);
    },
  );
  test(
    'Quran supplications resolve to complete verse ranges in every edition',
    () async {
      final ids =
          duas
              .map((x) => x['id'] as String)
              .where((x) => x.contains('quran'))
              .toSet();
      expect(duaVerses.keys.toSet(), ids);
      for (final lang in extensionLocales) {
        final contents = await loadExtraMeanings(
          lang,
          duaVerses.values.map((v) => v.$1).toSet(),
        );
        for (final e in duaVerses.entries) {
          final (chapter, start, end) = e.value;
          expect(start, inInclusiveRange(1, end));
          expect(
            end,
            lessThanOrEqualTo(contents[chapter]!.length),
            reason: e.key,
          );
          for (var i = start; i <= end; i++) {
            expect(contents[chapter]![i - 1].$1.trim(), isNotEmpty);
          }
        }
      }
    },
  );
}
