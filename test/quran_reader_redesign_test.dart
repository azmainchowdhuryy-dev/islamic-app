import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:islamic_app/features/quran/screens/short_surahs_screen.dart';

const _verse1 = ShortSurahVerse(
  number: 1,
  arabic: 'قُلْ هُوَ ٱللَّهُ أَحَدٌ',
  translation: 'বলুন, তিনি আল্লাহ, এক।',
  translationEn: 'Say: He is Allah, the One.',
  translationNotes: '',
);
const _verse2 = ShortSurahVerse(
  number: 2,
  arabic: 'ٱللَّهُ ٱلصَّمَدُ',
  translation: 'আল্লাহ অমুখাপেক্ষী।',
  translationEn: 'Allah, the Eternal Refuge.',
  translationNotes: '',
);
const _surah = ShortSurah(
  number: 112,
  nameBn: 'আল ইখলাস',
  nameAr: 'الإخلاص',
  ayahCount: 2,
  verses: [_verse1, _verse2],
);

Future<void> _open(WidgetTester tester, {bool dark = false}) async {
  tester.view.physicalSize = const Size(320, 720);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    MaterialApp(
      theme: dark ? ThemeData.dark() : ThemeData.light(),
      home: Scaffold(
        body: Builder(
          builder:
              (context) => TextButton(
                onPressed:
                    () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder:
                            (_) => const ShortSurahDetailScreen(surah: _surah),
                      ),
                    ),
                child: const Text('Open test Surah'),
              ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('Open test Surah'));
  await tester.pumpAndSettle();
}

double _size(WidgetTester tester, String key) =>
    tester.widget<Text>(find.byKey(Key(key)).first).style!.fontSize!;

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets(
    'two-finger pinch reflows Arabic and translation without paging',
    (tester) async {
      await _open(tester);
      final region = find.byKey(const Key('quran_reader_zoom_region'));
      final center = tester.getCenter(region);
      final initialArabic = _size(tester, 'quran_reader_arabic');
      final initialTranslation = _size(tester, 'quran_reader_translation');
      final first = await tester.startGesture(center - const Offset(35, 0));
      final second = await tester.startGesture(center + const Offset(35, 0));
      await tester.pump();
      await first.moveBy(const Offset(-25, 0));
      await second.moveBy(const Offset(25, 0));
      await tester.pump();
      expect(_size(tester, 'quran_reader_arabic'), greaterThan(initialArabic));
      expect(
        _size(tester, 'quran_reader_translation'),
        greaterThan(initialTranslation),
      );
      expect(find.text('Now · Ayah 1 / 4'), findsOneWidget);
      expect(
        tester.widget<PageView>(find.byType(PageView)).physics,
        isA<NeverScrollableScrollPhysics>(),
      );
      await first.moveBy(const Offset(30, 0));
      await second.moveBy(const Offset(-30, 0));
      await tester.pump();
      expect(_size(tester, 'quran_reader_arabic'), lessThan(initialArabic));
      await first.up();
      await second.up();
      await tester.pumpAndSettle();
      expect(
        tester.widget<PageView>(find.byType(PageView)).physics,
        isA<PageScrollPhysics>(),
      );
      await tester.tap(find.byKey(const Key('quran_reader_zoom_options')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('quran_reader_zoom_reset')));
      await tester.pump();
      Navigator.of(
        tester.element(find.byKey(const Key('quran_reader_zoom_reset'))),
      ).pop();
      await tester.pumpAndSettle();
      expect(_size(tester, 'quran_reader_arabic'), initialArabic);
      await tester.drag(region, const Offset(-230, 0));
      await tester.pumpAndSettle();
      expect(find.text('Now · Ayah 2 / 4'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'Opening the tenth distinct ayah shows the daily streak exactly once',
    (tester) async {
      final day = DateTime.now();
      final key =
          '${day.year}-${day.month.toString().padLeft(2, '0')}-${day.day.toString().padLeft(2, '0')}';
      SharedPreferences.setMockInitialValues({
        'quran_activity_ayahs_$key': [
          '112:2',
          '112:3',
          '112:4',
          '113:1',
          '113:2',
          '113:3',
          '113:4',
          '113:5',
          '114:1',
        ],
      });
      await _open(tester);
      for (
        var i = 0;
        i < 8 &&
            find.byKey(const Key('quran_streak_dialog')).evaluate().isEmpty;
        i++
      ) {
        await tester.pump(const Duration(milliseconds: 80));
      }
      final prefs = await SharedPreferences.getInstance();
      expect(
        prefs.getStringList('quran_activity_qualified_days'),
        contains(key),
      );
      expect(prefs.getString('quran_streak_last_notice_date'), key);
      final popup = find.byKey(const Key('quran_streak_dialog'));
      expect(popup, findsOneWidget);
      await tester.tap(find.byKey(const Key('quran_streak_continue')));
      await tester.pumpAndSettle();
      expect(popup, findsNothing);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Open test Surah'));
      await tester.pumpAndSettle();
      expect(popup, findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Labeled reader controls sit above the progress button', (
    tester,
  ) async {
    await _open(tester);
    final progress = find.byKey(const Key('quran_reader_mark_read'));
    final prev = tester.getCenter(
      find.byKey(const Key('quran_reader_previous')),
    );
    final play = tester.getCenter(find.byKey(const Key('quran_reader_play')));
    final next = tester.getCenter(find.byKey(const Key('quran_reader_next')));
    expect(play.dy, lessThan(tester.getTopLeft(progress).dy));
    expect(find.text('Previous ayah'), findsOneWidget);
    expect(find.text('Play'), findsOneWidget);
    expect(find.text('Next ayah'), findsOneWidget);
    expect(prev.dy, play.dy);
    expect(next.dy, play.dy);
    expect(prev.dx, lessThan(play.dx));
    expect(play.dx, lessThan(next.dx));
  });

  testWidgets('Saving a partial Surah never marks it complete', (tester) async {
    SharedPreferences.setMockInitialValues({
      'quran_activity_ayahs': ['112:2', '112:4'],
    });
    await _open(tester);
    final action = find.byKey(const Key('quran_reader_mark_read'));
    expect(find.text('Save progress'), findsOneWidget);
    final progressCount = find.byKey(const Key('quran_reader_read_count'));
    expect(tester.widget<Text>(progressCount).data, '3 / 4');
    final bar = tester.widget<LinearProgressIndicator>(
      find.byKey(const Key('quran_reader_progress')),
    );
    expect(bar.value, .75);
    expect(find.text('Now · Ayah 1 / 4'), findsOneWidget);
    await tester.tap(action);
    await tester.pumpAndSettle();
    expect(find.byType(ShortSurahDetailScreen), findsOneWidget);
    expect(find.textContaining('Progress saved: 3/4 ayahs'), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getStringList('noor_quran_read_surahs'), isNull);
    expect(prefs.getString('noor_quran_last_location'), '112:1');
  });

  testWidgets('Mark as read persists and opens the Surah catalog', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'quran_activity_ayahs': ['112:2', '112:3', '112:4'],
    });
    await _open(tester, dark: true);
    final scaffold = tester.widget<Scaffold>(
      find.byKey(const Key('quran_reader_scaffold')),
    );
    expect(scaffold.backgroundColor, const Color(0xFF0D231C));
    expect(find.byKey(const ValueKey('quran_reader_hero_112')), findsOneWidget);

    await tester.tap(find.byKey(const Key('quran_reader_mark_read')));
    await tester.pumpAndSettle();
    expect(find.byType(ShortSurahDetailScreen), findsNothing);
    expect(find.byKey(const Key('quran_tab_surah')), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getStringList('noor_quran_read_surahs'), ['112']);
    expect(prefs.getString('noor_quran_last_location'), '112:1');
    expect(tester.takeException(), isNull);
  });

  testWidgets('ordinary Back returns without marking the Surah read', (
    tester,
  ) async {
    await _open(tester);
    final scaffold = tester.widget<Scaffold>(
      find.byKey(const Key('quran_reader_scaffold')),
    );
    expect(scaffold.backgroundColor, const Color(0xFFEDE6D8));
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Open test Surah'), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getStringList('noor_quran_read_surahs'), isNull);
  });
  testWidgets(
    'narrow split-source reader shows actual ayah and only one heading',
    (tester) async {
      tester.view.physicalSize = const Size(320, 720);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      const verse = ShortSurahVerse(
        number: 4,
        arabic: 'إِنَّ مَعَ ٱلْعُسْرِ يُسْرًا',
        translation: 'অর্থ',
        translationEn: 'Reader fixture',
        translationNotes: '',
        translationNotesEn: '[1] Fixture explanatory note.',
        sourceSurahNumber: 94,
      );
      const division = ShortSurah(
        number: 1,
        nameBn: 'পরীক্ষা',
        nameAr: '',
        ayahCount: 1,
        verses: [verse],
      );
      await tester.pumpWidget(
        MaterialApp(
          builder:
              (context, child) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: TextScaler.linear(1.8)),
                child: child!,
              ),
          home: const ShortSurahDetailScreen(surah: division),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Now · Ayah 4 / 8'), findsOneWidget);
      expect(find.byKey(const Key('quran_reader_title')), findsOneWidget);
      expect(find.text('50%'), findsNothing);
      final bar = tester.widget<LinearProgressIndicator>(
        find.byKey(const Key('quran_reader_progress')),
      );
      expect(bar.value, .125);
      final tafsir = find.byKey(const ValueKey('quran_reader_tafsir_94-4'));
      final readerScroll = find.descendant(
        of: find.byKey(const ValueKey('quran-reader-94-4-0')),
        matching: find.byType(Scrollable),
      );
      await tester.scrollUntilVisible(tafsir, 110, scrollable: readerScroll);
      expect(tafsir, findsOneWidget);
      expect(
        find.textContaining('Fixture explanatory note', findRichText: true),
        findsNothing,
      );
      final title = find.text('Tafsir & notes');
      await Scrollable.ensureVisible(tester.element(title), alignment: .35);
      await tester.pumpAndSettle();
      await tester.tap(title.hitTestable());
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Fixture explanatory note', findRichText: true),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
}
