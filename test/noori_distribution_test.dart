import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:islamic_app/core/services/content_links.dart';
import 'package:islamic_app/core/services/first_run_language.dart';
import 'package:islamic_app/features/settings/screens/reading_month.dart';
import 'package:islamic_app/shared/widgets/library_search.dart';
import 'package:islamic_app/shared/widgets/content_actions.dart';
import 'package:islamic_app/features/quran/screens/short_surahs_screen.dart';
import 'dart:ui' as ui;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const host = 'noori.example';
  test('Only selected HTTPS content targets round trip', () {
    for (final path in [
      'quran/2',
      'quran/2/255',
      'hadith/bukhari-1',
      'dua/quran-2-201',
    ]) {
      for (final lang in appLanguages.keys) {
        final url = publicLink(path, lang, host: host)!;
        expect(readLink(url, host: host), path);
      }
    }
    for (final url in [
      'http://noori.example/share/en/quran/2',
      'https://noori.example.net/share/en/quran/2',
      'https://noori.example/share/en/profile/3',
      'https://noori.example/share/en/quran/0',
      'https://noori.example/share/en/quran/1%2F2',
    ]) {
      expect(readLink(url, host: host), isNull);
    }
    expect(publicLink('quran/2', 'bn', host: ''), isNull);
  });
  test('Banglish, numeric links and all source IDs', () async {
    expect(aliasQuery(' GHUMANOR DUA '), 'ঘুম');
    expect(parseAyahSearch(aliasQuery('ayatul kursi')), (2, 255));
    final rows = await libraryRows();
    expect(rows.length, 307);
    final ids = <String>{};
    for (final r in rows) {
      final key = '${r["kind"]}/${r["id"]}';
      expect(ids.add(key), isTrue);
      expect(publicLink(key, 'bn', host: host), isNotNull);
      for (final k in [
        'reference',
        'source',
        'verified_by',
        'arabic_text',
        'english_translation',
        'bangla_translation',
      ]) {
        expect((r[k] as String).trim(), isNotEmpty);
      }
    }
  });
  test(
    'Seven days across a year boundary count explicit valid records once',
    () async {
      SharedPreferences.setMockInitialValues({
        'quran_confirmed_2026-12-31': ['2:255', '2:255', '1:8'],
        'quran_confirmed_2026-12-25': ['2:2'],
        'prayer_tracker_2027-01-01': ['fajr', 'fajr', 'other'],
        'daily_amal_2027-01-01': ['morning', 'parents'],
      });
      final p = await SharedPreferences.getInstance();
      expect(readingSummary(p, DateTime(2027, 1, 1), 7), (1, 1, 2));
    },
  );
  test('All card palettes support a portrait story', () async {
    for (int i = 0; i < 10; i++) {
      final bytes = await renderSourceCard(
        'Noori',
        '',
        'Test',
        'Reference',
        theme: i,
        story: true,
      );
      final codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      expect(frame.image.width, 1080);
      expect(frame.image.height, 1920);
      frame.image.dispose();
      codec.dispose();
    }
  });
  testWidgets('Search submits from the keyboard, and clears old results', (
    t,
  ) async {
    await t.pumpWidget(const MaterialApp(home: LibrarySearch()));
    await t.enterText(find.byType(TextField), '২:২৫৫');
    await t.testTextInput.receiveAction(TextInputAction.search);
    await t.pump();
    expect(t.takeException(), isNull);
    await t.tap(find.byIcon(Icons.clear));
    await t.pump();
    expect(find.text('2:255'), findsOneWidget);
    expect(t.takeException(), isNull);
  });
  testWidgets('Calendar and search fit narrow screens in all UI locales', (
    t,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    t.view.physicalSize = const Size(340, 720);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    for (final lang in appLanguages.keys) {
      for (final page in [ReadingMonth(prefs), const LibrarySearch()]) {
        await t.pumpWidget(
          MaterialApp(
            locale: Locale(lang),
            supportedLocales: appLanguages.keys.map((s) => Locale(s)),
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            home: page,
          ),
        );
        await t.pumpAndSettle();
        expect(t.takeException(), isNull, reason: lang);
      }
    }
  });
}
