import 'dart:convert';
import 'dart:io';
import 'package:islamic_app/features/learning/dictionary.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:islamic_app/features/learning/library.dart';
import 'package:islamic_app/features/learning/lessons.dart';

import 'package:islamic_app/features/learning/biographies.dart';

void main() {
  test(
    'All life episodes have both summaries and the exact offline source list',
    () {
      final prophets = readings.where((x) => x.section == 'prophets');
      expect(biographies.keys, unorderedEquals(prophets.map((x) => x.id)));
      for (final x in prophets) {
        final episodes = biographies[x.id]!;
        expect(episodes.length, greaterThanOrEqualTo(2));
        expect(episodes.expand((e) => e.verses), orderedEquals(x.references));
        for (final e in episodes) {
          expect(e.bn, isNotEmpty);
          expect(e.en, isNotEmpty);
          final actual = <String>[];
          for (final range in e.range.split(' ')) {
            final a = range.split(':');
            final v = a.last.split('-').map(int.parse);
            for (int i = v.first; i <= v.last; i++) {
              actual.add('${a.first}:$i');
            }
          }
          expect(actual, orderedEquals(e.verses));
        }
      }
    },
  );
  test(
    'Every prayer step shows bundled photographs, with both turns for salam',
    () {
      for (final f in [true, false]) {
        for (final i in prayerSequence(4)) {
          final photos = prayerPhotos(i, female: f);
          expect(photos, isNotEmpty);
          if (i == 9) expect(photos, ['right', 'left']);
          for (final k in photos) {
            expect(
              File('assets/images/learn_$k.jpg').readAsBytesSync().take(2),
              [255, 216],
            );
          }
        }
      }
    },
  );

  test('Glossary spellings, localized meanings and bundled photos', () {
    final names = glossary.values.expand((row) => row.split(' ')).toList();
    expect(names, hasLength(1000));
    expect(names.map((n) => n.toLowerCase()).toSet(), hasLength(names.length));
    for (final row in glossary.keys) {
      expect(row.split('|'), hasLength(learningLocales.length));
      expect(row.split('|').every((m) => m.trim().isNotEmpty), isTrue);
    }
    for (final k in [
      'wudu',
      'w1',
      'w2',
      'w5',
      'prayer',
      'takbir',
      'qiyam',
      'ruku',
      'sajda',
      'sit',
    ]) {
      final img = File('assets/images/learn_$k.jpg').readAsBytesSync();
      expect(img.take(2), [255, 216]);
    }
  });
  testWidgets('Name dictionary filters and saves locally', (t) async {
    await t.pumpWidget(
      const MaterialApp(home: LearningLibrary(section: 'names')),
    );
    await t.pumpAndSettle();
    await t.tap(find.text('Name dictionary · 1000'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), 'Sabir');
    await t.pumpAndSettle();
    expect(find.widgetWithText(ListTile, 'Sabir'), findsOneWidget);
    await t.tap(
      find.descendant(
        of: find.widgetWithText(ListTile, 'Sabir'),
        matching: find.byIcon(Icons.bookmark_border),
      ),
    );
    await t.pumpAndSettle();
    await t.tap(find.byIcon(Icons.bookmarks_outlined));
    await t.pumpAndSettle();
    expect(find.widgetWithText(ListTile, 'Sabir'), findsOneWidget);
    expect(find.byIcon(Icons.bookmark), findsOneWidget);
  });

  test('Unique readings, localized labels and valid offline references', () {
    expect(readings.map((r) => r.id).toSet().length, readings.length);
    expect(readings.where((x) => x.section == 'prophets').length, 25);
    final chapters = <String, dynamic>{};
    for (final f in Directory(
      'assets/data',
    ).listSync().whereType<File>().where((f) => f.path.contains('mushaf_'))) {
      chapters.addAll(
        jsonDecode(utf8.decode(gzip.decode(f.readAsBytesSync())))
            as Map<String, dynamic>,
      );
    }
    for (final label in [
      libraryTitle,
      sourcesTitle,
      ...sections.values,
      for (final r in readings)
        if (r.note.isNotEmpty) r.note,
      ...readings.map((x) => x.title),
    ]) {
      expect(label.split('|'), hasLength(9));
      for (final lang in learningLocales) {
        expect(localLesson(label, lang).trim(), isNotEmpty);
      }
    }
    for (final x in readings) {
      expect(sections.containsKey(x.section), true);
      for (final r in x.references) {
        if (RegExp(r'^(bukhari|muslim|abudawud):[1-9]\d*[a-z]?$').hasMatch(r)) {
          continue;
        }
        final a = r.split(':');
        final verse = chapters[a.first]['verses'][int.parse(a.last) - 1];
        expect(verse['number'], int.parse(a.last));
        expect(verse['arabic'], isNotEmpty);
      }
    }
  });
  test(
    'Prayer order has two prostrations in each unit and one final sitting',
    () {
      for (final count in dailyUnits) {
        final seq = prayerSequence(count);
        for (final step in [2, 3, 4, 5, 6, 7]) {
          expect(seq.where((x) => x == step).length, count);
        }
        expect(seq.where((x) => x == 10).length, count > 2 ? 1 : 0);
        expect(seq.last, 9);
      }
    },
  );

  test('Arabic text stays unchanged across all offline languages', () async {
    final refs =
        readings
            .expand((x) => x.references)
            .where((x) => int.tryParse(x.split(':').first) != null)
            .toSet();
    final seen = <String, String>{};
    for (final l in learningLocales) {
      for (final r in refs) {
        final v = await readVerse(r, l);
        expect(v.$1.trim(), isNotEmpty, reason: '$l $r');
        expect(seen.putIfAbsent(r, () => v.$1), v.$1, reason: '$l $r');
        if (l != 'ar') expect(v.$2.trim(), isNotEmpty, reason: '$l $r');
      }
    }
  }, timeout: const Timeout(Duration(minutes: 4)));
  setUp(() => SharedPreferences.setMockInitialValues({}));
  testWidgets('Search, sources, bookmarks and resume', (t) async {
    await t.pumpWidget(const MaterialApp(home: LearningLibrary()));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), 'iqamah');
    await t.pumpAndSettle();
    await t.tap(find.text('Iqamah'));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('Sources and numbers'));
    await t.pumpAndSettle();
    expect(find.text('Ṣaḥīḥ al-Bukhārī 605'), findsOneWidget);
    await t.pageBack();
    await t.pumpAndSettle();
    await t.tap(find.byIcon(Icons.bookmark_border));
    await t.pumpAndSettle();
    expect(find.byIcon(Icons.bookmark), findsOneWidget);
    await t.pageBack();
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), '');
    await t.pumpAndSettle();
    expect(find.text('Continue'), findsOneWidget);
  });
  testWidgets('Compact quiz opens source index', (t) async {
    await t.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => t.binding.setSurfaceSize(null));
    await t.pumpWidget(
      const MaterialApp(home: LearningLibrary(section: 'kids')),
    );
    await t.pumpAndSettle();
    await t.tap(find.text('Quiz'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    expect(find.text('Which reading contains this verse?'), findsOneWidget);
    await t.tap(find.byTooltip('Sources and numbers'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    expect(find.text('Qur’an 31:13'), findsWidgets);
    await t.pumpWidget(const SizedBox());
  });
  testWidgets('Prayer and counter tools', (t) async {
    await t.pumpWidget(
      const MaterialApp(home: LearningLibrary(section: 'prayer')),
    );
    await t.pumpAndSettle();
    await t.tap(find.text('Prayer steps'));
    await t.pumpAndSettle();
    await t.tap(find.text('Women'));
    await t.pumpAndSettle();
    await t.tap(find.byIcon(Icons.arrow_forward).last);
    await t.pumpAndSettle();
    expect(find.text('Opening takbir'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    await t.pumpWidget(
      const MaterialApp(home: LearningLibrary(section: 'hajj')),
    );
    await t.pumpAndSettle();
    for (var i = 0; i < 8; i++) {
      await t.tap(find.byKey(const Key('add-tawaf')));
      await t.pumpAndSettle();
    }
    expect(find.text('7 / 7'), findsOneWidget);
    expect(find.text('0 / 7'), findsOneWidget);
  });
}
