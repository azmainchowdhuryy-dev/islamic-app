import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart' as fl;
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_app/features/quran/screens/short_surahs_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  quranDivisionNavigationTests();

  test('all 114 surah names have localized prefixes and revelation labels', () {
    expect(getBengaliSurahName(1), 'সূরা আল ফাতিহা');
    expect(getEnglishSurahName(1), 'Surah Al-Fatihah');
    expect(getEnglishSurahName(3), 'Surah Al-Imran');
    expect(getSurahRevelationLabel(1), 'মাক্কি');
    expect(getSurahRevelationLabel(2), 'মাদানি');
    for (var number = 1; number <= 114; number++) {
      expect(getBengaliSurahName(number), startsWith('সূরা '));
      expect(getEnglishSurahName(number), startsWith('Surah '));
      expect(getSurahRevelationLabel(number), anyOf('মাক্কি', 'মাদানি'));
    }
    expect(() => getBengaliSurahName(0), throwsRangeError);
    expect(() => getSurahRevelationLabel(115), throwsRangeError);
  });

  test('loads the 26 selected surahs in the requested order', () async {
    final surahs = await loadShortSurahs();

    expect(surahs, hasLength(26));
    expect(surahs.first.number, 1);
    expect(surahs.first.nameBn, 'আল-ফাতিহা');
    expect(surahs.first.ayahCount, 7);
    expect(surahs.first.verses, hasLength(7));
    expect(
      surahs.map((surah) => surah.number).toList(),
      [1, 90, 91, 92, 93, 94, 95, 96, 97, 98, 99, 100, 101, 102, 103, 104, 105, 106, 107, 108, 109, 110, 111, 112, 113, 114],
    );
    expect(
      surahs.map((surah) => surah.ayahCount).toList(),
      [7, 20, 15, 21, 11, 8, 8, 19, 5, 8, 8, 11, 11, 8, 3, 9, 5, 4, 7, 3, 6, 3, 5, 4, 5, 6],
    );
    expect(surahs.last.number, 114);
  });

  test('Arabic and Bengali remain readable without English network access', () async {
    final saved = await loadSurahByNumber(94);
    final open = await withEnglishIfAvailable(saved, load: (_) async {
      throw StateError('No network connection');
    });
    expect(open, same(saved));
    expect(open.verses[5].number, 6);
    expect(open.verses[5].arabic, isNotEmpty);
    expect(open.verses[5].translation, isNotEmpty);
    expect(open.verses[5].translationEn, isNull);
  });

  test('every selected surah has sequential Arabic and Bengali verses', () async {
    final surahs = await loadShortSurahs();

    for (final surah in surahs) {
      expect(surah.verses, hasLength(surah.ayahCount));
      for (var i = 0; i < surah.verses.length; i++) {
        final verse = surah.verses[i];
        expect(verse.number, i + 1);
        expect(verse.arabic.trim(), isNotEmpty);
        expect(verse.translation.trim(), isNotEmpty);
      }
    }
  });
  test('content source metadata records the exact publishers and editions', () async {
    final raw = await rootBundle.loadString('assets/data/short_surahs.json');
    final data = jsonDecode(raw) as Map<String, dynamic>;
    final arabic = data['arabic_source'] as Map<String, dynamic>;
    final translation = data['translation'] as Map<String, dynamic>;

    expect(arabic['title'], 'Tanzil Quran Text (Uthmani, Version 1.1)');
    expect(arabic['copyright'], 'Copyright (C) 2007-2021 Tanzil Project');
    expect(arabic['license'], 'Creative Commons Attribution 3.0');
    expect(arabic['source_url'], 'https://tanzil.net');
    expect(translation['source'], 'QuranEnc.com');
    expect(translation['title'], contains('যাকারিয়া'));
    expect(translation['key'], 'bengali_zakaria');
    expect(translation['version'], '1.1.1');
    expect(
      translation['source_url'],
      'https://quranenc.com/bn/browse/bengali_zakaria',
    );
  });


  test('Alafasy ayah audio URLs use padded surah and ayah numbers', () {
    expect(
      buildAyahAudioUrl(1, 1),
      'https://verses.quran.foundation/Alafasy/mp3/001001.mp3',
    );
    expect(
      buildAyahAudioUrl(114, 6),
      'https://verses.quran.foundation/Alafasy/mp3/114006.mp3',
    );
  });

  test('shared ayah text preserves the published translation and attribution', () {
    final text = buildAyahShareText(
      surahName: 'আল-ফাতিহা',
      ayahNumber: 1,
      arabic: 'بِسْمِ اللَّهِ',
      translation: 'আল্লাহর নামে [১]',
    );

    expect(text, contains('আল-ফাতিহা | আয়াত ১\n'));
    expect(text, contains('বাংলা অর্থ: আল্লাহর নামে [১]\n'));
    expect(text, contains('QuranEnc.com (সংস্করণ 1.1.1)'));
    expect(text, isNot(contains(r'\n')));
  });

  test('Bengali display digits and concise tafsir preview are formatted', () {
    expect(toBengaliDigits('Ayah 1: 2, 3, 4'), 'Ayah ১: ২, ৩, ৪');
    const note = '<b>ব্যাখ্যা:</b> এই আয়াতে আল্লাহর কাছে আশ্রয় চাইতে বলা হয়েছে। '
        'এটি একটি দীর্ঘ ব্যাখ্যার নমুনা।';
    // No cut mid-sentence when the opening sentence alone exceeds the limit.
    expect(buildShortTafsir(note, maxLength: 42), isEmpty);
    const first = 'ব্যাখ্যা: এই আয়াতে আল্লাহর কাছে আশ্রয় চাইতে বলা হয়েছে।';
    expect(buildShortTafsir(note, maxLength: first.length), first);
  });

  testWidgets('English reader shows one ayah and advances with the next button', (tester) async {
    const surah = ShortSurah(
      number: 1,
      nameBn: 'আল-ফাতিহা',
      nameAr: 'الْفَاتِحَة',
      ayahCount: 2,
      verses: [
        ShortSurahVerse(
          number: 1,
          arabic: 'بِسْمِ اللَّهِ',
          translation: 'আল্লাহর নামে',
          translationNotes: 'প্রথম আয়াতের সংক্ষিপ্ত ব্যাখ্যা।',
          translationEn: 'In the name of Allah',
        ),
        ShortSurahVerse(
          number: 2,
          arabic: 'الْحَمْدُ لِلَّهِ',
          translation: 'সকল প্রশংসা আল্লাহর',
          translationNotes: 'দ্বিতীয় আয়াতের সংক্ষিপ্ত ব্যাখ্যা।',
          translationEn: 'All praise is due to Allah'
        ),
      ],
    );

    await tester.pumpWidget(
      const MaterialApp(
        locale: Locale('en'),
        supportedLocales: [Locale('bn'), Locale('en')],
        localizationsDelegates: [
          fl.GlobalMaterialLocalizations.delegate,
          fl.GlobalWidgetsLocalizations.delegate,
          fl.GlobalCupertinoLocalizations.delegate,
        ],
        home: ShortSurahDetailScreen(surah: surah),
      ),
    );

    expect(find.text('In the name of Allah'), findsOneWidget);
    expect(find.text('All praise is due to Allah'), findsNothing);
    await tester.tap(find.byKey(const Key('quran_reader_next')));
    await tester.pumpAndSettle();

    expect(find.text('All praise is due to Allah'), findsOneWidget);
    expect(find.text('In the name of Allah'), findsNothing);
    expect(find.text('Ayah 2 / 7'), findsOneWidget);

    final translation = tester.widget<Text>(find.text('All praise is due to Allah'));
    expect(translation.textAlign, TextAlign.center);
    expect(find.text('মিশারি রাশিদ আল-আফাসি'), findsNothing);
    expect(find.text('তিলাওয়াত: Quran Foundation, Alafasy'), findsNothing);
    expect(find.byIcon(Icons.play_arrow_rounded), findsOneWidget);

    await tester.drag(find.byType(PageView), const Offset(500, 0));
    await tester.pumpAndSettle();
    expect(find.text('In the name of Allah'), findsOneWidget);
    expect(find.text('All praise is due to Allah'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets('English locale displays English translation only', (tester) async {
    const surah = ShortSurah(
      number: 1,
      nameBn: 'আল-ফাতিহা',
      nameAr: 'الْفَاتِحَة',
      ayahCount: 1,
      verses: [
        ShortSurahVerse(
          number: 1,
          arabic: 'بِسْمِ اللَّهِ',
          translation: 'আল্লাহর নামে',
          translationNotes: 'বাংলা ব্যাখ্যা',
          translationEn: 'In the name of Allah, the Entirely Merciful, the Especially Merciful.',
          translationNotesEn: 'A short English explanation.',
        ),
      ],
    );
    await tester.pumpWidget(const MaterialApp(
      locale: Locale('en'),
      supportedLocales: [Locale('bn'), Locale('en')],
      localizationsDelegates: [
          fl.GlobalMaterialLocalizations.delegate,
          fl.GlobalWidgetsLocalizations.delegate,
          fl.GlobalCupertinoLocalizations.delegate,
        ],
      home: ShortSurahDetailScreen(surah: surah),
    ));
    expect(find.text('In the name of Allah, the Entirely Merciful, the Especially Merciful.'), findsOneWidget);
    expect(find.text('আল্লাহর নামে'), findsNothing);
    expect(find.byKey(const Key('quran_reader_translation')), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  test('translation notes render bold markup without exposing HTML tags', () {
    const note = '<b>শিরোনাম:</b> ব্যাখ্যার মূল অংশ।';
    final spans = buildTranslationNoteSpans(note, const TextStyle(fontSize: 14));
    final rendered = TextSpan(children: spans);

    expect(rendered.toPlainText(), 'শিরোনাম: ব্যাখ্যার মূল অংশ।');
    expect(spans.first.style?.fontWeight, FontWeight.bold);
    expect(spans.last.style?.fontWeight, isNull);
  });

}


void quranDivisionNavigationTests() {
  test('Juz and page navigation URLs use the correct Quran.com endpoints', () {
    expect(
      buildQuranDivisionUri(isJuz: true, number: 30).path,
      '/api/v4/verses/by_juz/30',
    );
    expect(
      buildQuranDivisionUri(isJuz: false, number: 604).path,
      '/api/v4/verses/by_page/604',
    );
    expect(
      buildQuranDivisionUri(isJuz: true, number: 5, page: 3).queryParameters['page'],
      '3',
    );
    expect(
      buildQuranDivisionUri(isJuz: true, number: 30, page: 20).queryParameters['page'],
      '20',
    );
    expect(
      () => buildQuranDivisionUri(isJuz: true, number: 30, page: 21),
      throwsRangeError,
    );
    expect(
      buildQuranDivisionUri(isJuz: true, number: 1).queryParameters['per_page'],
      '50',
    );
  });

  test('Quran division navigation rejects out-of-range values', () {
    expect(
      () => buildQuranDivisionUri(isJuz: true, number: 31),
      throwsRangeError,
    );
    expect(
      () => buildQuranDivisionUri(isJuz: false, number: 605),
      throwsRangeError,
    );
  });

  test('division reader keeps the original surah identity on every verse', () {
    const verse = ShortSurahVerse(
      number: 255,
      arabic: 'اللَّهُ لَا إِلَٰهَ إِلَّا هُوَ',
      translation: 'আল্লাহ, তিনি ছাড়া কোনো উপাস্য নেই',
      translationNotes: '',
      sourceSurahNumber: 2,
      sourceSurahNameBn: 'আল-বাকারা',
      sourceSurahNameAr: 'البقرة',
    );
    expect(verse.sourceSurahNumber, 2);
    expect(verse.sourceSurahNameBn, 'আল-বাকারা');
    expect(verse.sourceSurahNameAr, 'البقرة');
  });

  test('Quran verse keys resolve to a surah and ayah', () {
    expect(parseQuranVerseKey('2:255'), [2, 255]);
    expect(parseQuranVerseKey('114:6'), [114, 6]);
    expect(() => parseQuranVerseKey('0:1'), throwsFormatException);
    expect(() => parseQuranVerseKey('2:x'), throwsFormatException);
  });
}

