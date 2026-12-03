import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:islamic_app/core/services/prefs.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_app/features/quran/screens/short_surahs_screen.dart';

Future<void> pumpReaderWidget(
  WidgetTester tester,
  Widget home, {
  ThemeData? theme,
}) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [sharedPrefsProvider.overrideWithValue(prefs)],
      child: MaterialApp(
        theme: theme,
        darkTheme: theme,
        themeMode: theme == null ? ThemeMode.system : ThemeMode.dark,
        home: home,
      ),
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  quranDivisionNavigationTests();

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

  test('all 114 surahs have offline Bengali names and correct serials', () {
    expect(bengaliSurahNames, hasLength(114));
    expect(bengaliSurahNameForNumber(1), 'ফাতেহা');
    expect(bengaliSurahNameForNumber(90), 'বালাদ');
    expect(bengaliSurahNameForNumber(114), 'নাস');
    expect(() => bengaliSurahNameForNumber(0), throwsRangeError);
    expect(() => bengaliSurahNameForNumber(115), throwsRangeError);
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
    final pronunciation = data['pronunciation_source'] as Map<String, dynamic>;
    expect(pronunciation['publisher'], contains('Ministry of Religious Affairs'));
    expect(pronunciation['method'], 'Official Bengali transliteration (বাংলা প্রতিবর্ণায়ন)');
    expect(pronunciation['source_url'], 'https://www.quran.gov.bd/quran/pdf/ab/fab.pdf');
    expect(pronunciation['status'], contains('alignment must be checked'));
  });

  test('verified Bengali pronunciation is returned as text, never as an image URL', () {
    const verified = ShortSurahVerse(
      number: 1,
      arabic: 'بِسْمِ اللَّهِ',
      translation: 'আল্লাহর নামে',
      translationNotes: '',
      pronunciationBn: 'বিসমিল্লাহির রাহমানির রাহিম',
    );
    const unverified = ShortSurahVerse(
      number: 2,
      arabic: 'الْحَمْدُ لِلَّهِ',
      translation: 'সকল প্রশংসা আল্লাহর',
      translationNotes: '',
    );

    expect(getVerifiedBengaliPronunciation(verified), 'বিসমিল্লাহির রাহমানির রাহিম');
    expect(getVerifiedBengaliPronunciation(unverified), isNull);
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
    expect(text, contains('বাংলা অর্থ: আল্লাহর নামে\n'));
    expect(text, isNot(contains('[১]')));
    expect(text, contains('QuranEnc.com (সংস্করণ 1.1.1)'));
    expect(text, isNot(contains(r'\n')));
  });

  test('Quran text cleanup removes numeric footnote references only', () {
    expect(cleanQuranDisplayText('আল্লাহর নামে [১] এবং [2]'), 'আল্লাহর নামে এবং');
    expect(
      cleanQuranDisplayText('(1) In the name of Allah,[2]', removeVersePrefix: true),
      'In the name of Allah,',
    );
    expect(
      cleanQuranDisplayText('[All] praise is due to Allah [1]'),
      '[All] praise is due to Allah',
    );
  });

  test('English QuranEnc translation and tafsir are mapped by ayah number', () {
    final payload = {
      'result': List.generate(7, (index) => {
        'aya': '${index + 1}',
        'arabic_text': 'آية',
        'translation': index == 0
            ? '(1) In the name of Allah,[2]'
            : 'Verse ${index + 1} [3]',
        'footnotes': index == 0 ? '[2]- Allah is the proper name of God.' : '',
      }),
    };
    final verses = parseEnglishQuranEncTranslation(payload, 1);
    expect(verses, hasLength(7));
    expect(verses.first.number, 1);
    expect(verses.first.translation, 'In the name of Allah,');
    expect(verses.first.translationNotes, 'Allah is the proper name of God.');
    expect(verses.last.translation, 'Verse 7');
    expect(
      () => parseEnglishQuranEncTranslation({'result': payload['result']!.take(6).toList()}, 1),
      throwsFormatException,
    );
  });

  test('Bengali display digits and concise tafsir preview are formatted', () {
    expect(toBengaliDigits('Ayah 1: 2, 3, 4'), 'Ayah ১: ২, ৩, ৪');
    const note = '<b>ব্যাখ্যা:</b> এই আয়াতে আল্লাহর কাছে আশ্রয় চাইতে বলা হয়েছে। '
        'এটি একটি দীর্ঘ ব্যাখ্যার নমুনা।';
    final short = buildShortTafsir(note, maxLength: 42);
    expect(short, isNot(contains('<b>')));
    expect(short.length, lessThanOrEqualTo(42));
    expect(short, startsWith('ব্যাখ্যা:'));
  });

  testWidgets('reader shows one ayah and places previous and next around play', (tester) async {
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
        ),
        ShortSurahVerse(
          number: 2,
          arabic: 'الْحَمْدُ لِلَّهِ',
          translation: 'সকল প্রশংসা আল্লাহর',
          translationNotes: 'দ্বিতীয় আয়াতের সংক্ষিপ্ত ব্যাখ্যা।',
        ),
      ],
    );

    await pumpReaderWidget(
      tester,
      const ShortSurahDetailScreen(surah: surah),
    );

    expect(find.text('আল্লাহর নামে'), findsOneWidget);
    expect(find.text('সকল প্রশংসা আল্লাহর'), findsNothing);
    final ayahCountText = tester.widget<Text>(find.text('২ আয়াত'));
    expect(
      ayahCountText.style?.color,
      Theme.of(tester.element(find.text('২ আয়াত'))).colorScheme.onPrimary,
    );

    expect(find.byIcon(Icons.skip_previous_rounded), findsOneWidget);
    expect(find.byIcon(Icons.skip_next_rounded), findsOneWidget);
    final previousRect = tester.getRect(find.byIcon(Icons.skip_previous_rounded));
    final playRect = tester.getRect(find.byIcon(Icons.play_arrow_rounded));
    final nextRect = tester.getRect(find.byIcon(Icons.skip_next_rounded));
    expect(previousRect.center.dx, lessThan(playRect.center.dx));
    expect(nextRect.center.dx, greaterThan(playRect.center.dx));
    expect(find.text('الْفَاتِحَة'), findsNothing);
    expect(find.byKey(const Key('surah_night_illustration')), findsOneWidget);
    final illustrationRect = tester.getRect(find.byKey(const Key('surah_night_illustration')));
    expect(illustrationRect.height, 176);
    expect(find.byType(Image), findsNothing);

    final nextControl = find.byIcon(Icons.skip_next_rounded);
    await tester.ensureVisible(nextControl);
    await tester.pumpAndSettle();
    await tester.tap(nextControl);
    await tester.pumpAndSettle();

    expect(find.text('সকল প্রশংসা আল্লাহর'), findsOneWidget);
    expect(find.text('আল্লাহর নামে'), findsNothing);
    expect(find.text('২ / ২'), findsOneWidget);

    final translation = tester.widget<Text>(find.text('সকল প্রশংসা আল্লাহর'));
    expect(translation.textAlign, TextAlign.center);
    expect(find.text('মিশারি রাশিদ আল-আফাসি'), findsNothing);
    expect(find.text('তিলাওয়াত: Quran Foundation, Alafasy'), findsNothing);
    expect(find.byIcon(Icons.play_arrow_rounded), findsOneWidget);

    await tester.drag(find.byType(PageView), const Offset(500, 0));
    await tester.pumpAndSettle();
    expect(find.text('আল্লাহর নামে'), findsOneWidget);
    expect(find.text('সকল প্রশংসা আল্লাহর'), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  testWidgets('written Bengali pronunciation remains clear in dark mode', (tester) async {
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
          translationNotes: '',
          pronunciationBn: 'বিসমিল্লাহির রাহমানির রাহিম',
        ),
      ],
    );

    await pumpReaderWidget(
      tester,
      const ShortSurahDetailScreen(surah: surah),
      theme: ThemeData.dark(),
    );

    final pronunciation = tester.widget<SelectableText>(find.byType(SelectableText).first);
    expect(pronunciation.data, 'বিসমিল্লাহির রাহমানির রাহিম');
    expect(pronunciation.style?.color, Colors.white);
    expect(pronunciation.style?.fontSize, 22);
    expect(find.byType(Image), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('reader opens the five-area makhraj guide', (tester) async {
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
          translationNotes: '',
        ),
      ],
    );
    await pumpReaderWidget(
      tester,
      const ShortSurahDetailScreen(surah: surah),
    );
    await tester.ensureVisible(find.text('মাখরাজ সহায়িকা'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('মাখরাজ সহায়িকা'));
    await tester.pumpAndSettle();

    expect(find.text('১. আল-জাওফ (الجوف)'), findsOneWidget);
    expect(find.text('২. আল-হালক (الحلق)'), findsOneWidget);
    expect(find.text('৩. আল-লিসান (اللسان)'), findsOneWidget);
    expect(find.text('৪. আশ-শাফাতান (الشفتان)'), findsOneWidget);
    expect(find.text('৫. আল-খাইশুম (الخيشوم)'), findsOneWidget);
    expect(find.textContaining('যোগ্য শিক্ষকের কাছে'), findsOneWidget);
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

  test('Quran division sequence rejects missing, duplicate and reordered ayahs', () {
    expect(isValidQuranDivisionVerseSequence(['1:1', '1:2', '1:3']), isTrue);
    expect(isValidQuranDivisionVerseSequence(['1:7', '2:1', '2:2']), isTrue);
    expect(isValidQuranDivisionVerseSequence(['1:1', '1:3']), isFalse);
    expect(isValidQuranDivisionVerseSequence(['1:1', '1:1']), isFalse);
    expect(isValidQuranDivisionVerseSequence(['2:1', '1:7']), isFalse);
    expect(isValidQuranDivisionVerseSequence(['114:6', '115:1']), isFalse);
  });

  test('Quran verse keys resolve to a surah and ayah', () {
    expect(parseQuranVerseKey('2:255'), [2, 255]);
    expect(parseQuranVerseKey('114:6'), [114, 6]);
    expect(() => parseQuranVerseKey('0:1'), throwsFormatException);
    expect(() => parseQuranVerseKey('2:x'), throwsFormatException);
  });
}

