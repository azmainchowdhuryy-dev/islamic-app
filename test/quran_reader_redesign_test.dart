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
      expect(find.text('Ayah 1'), findsOneWidget);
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
      await tester.tap(find.byKey(const Key('quran_reader_zoom_reset')));
      await tester.pump();
      expect(_size(tester, 'quran_reader_arabic'), initialArabic);
      await tester.drag(region, const Offset(-230, 0));
      await tester.pumpAndSettle();
      expect(find.text('Ayah 2'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets('Mark as read persists and opens the Surah catalog', (
    tester,
  ) async {
    await _open(tester, dark: true);
    final scaffold = tester.widget<Scaffold>(
      find.byKey(const Key('quran_reader_scaffold')),
    );
    expect(scaffold.backgroundColor, const Color(0xFF0D1A18));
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
}
