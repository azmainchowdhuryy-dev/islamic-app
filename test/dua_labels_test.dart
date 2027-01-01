import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_app/core/localization/noori_labels.dart';
import 'package:islamic_app/features/hadith/screens/dua_labels.dart';

void main() {
  final items =
      (jsonDecode(File('assets/data/dua.json').readAsStringSync()) as List)
          .cast<Map<String, dynamic>>();
  for (final lang in extensionLocales) {
    test('Every dua has a searchable caption in $lang', () {
      expect(items.length, 110);
      for (final item in items) {
        final label = duaLabel(item, lang);
        expect(label, isNotEmpty);
        expect(
          label,
          isNot(uiLabel(lang, item['category_en'])),
          reason: item['id'],
        );
        expect(label, isNot(contains(RegExp(r'[ঀ-৿]'))));
      }
      expect(duaLabel(items.first, lang), contains('2:255'));
    });
  }
}
