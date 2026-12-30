import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_app/core/localization/expanded_labels.dart';
import 'package:islamic_app/core/localization/noori_labels.dart';
import 'package:islamic_app/shared/widgets/noori_text.dart';
import 'package:islamic_app/features/quran/screens/short_surahs_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('Four interface languages have populated slots', () {
    expect(extensionLocales, ['id', 'ms', 'tr', 'fr']);
    for (final item in expandedLabels.entries) {
      expect(item.value.length, 4, reason: item.key);
      for (final v in item.value) {
        expect(v.trim(), isNotEmpty, reason: item.key);
      }
    }
    expect(localizedCaption('fr', '29 December 2026'), '29 décembre 2026');
    expect(localizedCaption('tr', '8 Feb'), '8 Şub');
    expect(localizedCaption('fr', 'Day 9 of Ramadan'), 'Jour 9 du ramadan');
    for (final lang in extensionLocales) {
      for (final label in [
        'Estimated start',
        'Until iftar',
        'Fajr begins',
        'Maghrib begins',
        'Current Ramadan',
      ]) {
        expect(localizedCaption(lang, label), isNot(label), reason: lang);
      }
    }
    expect(localizedCaption('en', 'Daily Ayah'), 'Daily Ayah');
  });
  for (final lang in extensionLocales) {
    test('Load every offline chapter and search in $lang', () async {
      final data = await loadExtraMeanings(
        lang,
        List.generate(114, (i) => i + 1),
      );
      expect(data.length, 114);
      final verses = data.values.expand((v) => v);
      expect(verses.length, 6236);
      expect(verses.every((v) => v.$1.trim().isNotEmpty), isTrue);
      final first = data[1]!.first.$1;
      final hits = await findAyahs(first.substring(0, 8), language: lang);
      expect(hits, contains((1, 1, first)));
      expect(translationCredit(lang), contains(translationSources[lang]!.$3));
    });
  }
}
