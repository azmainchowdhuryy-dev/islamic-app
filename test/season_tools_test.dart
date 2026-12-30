import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:islamic_app/core/localization/season.dart';
import 'package:islamic_app/features/ramadan/screens/season_tools.dart';

void main() {
  test('every seasonal label has nine nonempty translations', () {
    for (final item in seasonWords.entries) {
      expect(item.value.length, seasonLanguages.length);
      for (final l in seasonLanguages) {
        expect(season(l, item.key).trim(), isNotEmpty);
      }
    }
  });
  testWidgets('exclude Eid and future dates, cap at six and separate years', (
    t,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final p = await SharedPreferences.getInstance();
    Future<void> show(int year, int day) => t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ListView(
            children: [ShawwalCard(year: year, day: day, prefs: p, lang: 'en')],
          ),
        ),
      ),
    );
    Finder chip(int n) => find.byKey(Key('shawwal_$n'));
    await show(1448, 1);
    expect(find.byType(FilterChip), findsNothing);
    await show(1448, 8);
    expect(chip(1), findsNothing);
    expect(chip(9), findsNothing);
    for (int n = 2; n <= 7; n++) {
      await t.tap(chip(n));
      await t.pumpAndSettle();
    }
    expect(t.widget<FilterChip>(chip(8)).onSelected, isNull);
    expect(p.getStringList('shawwal_six_1448')!.length, 6);
    await t.tap(chip(2));
    await t.pumpAndSettle();
    expect(t.widget<FilterChip>(chip(8)).onSelected, isNotNull);
    await show(1449, 9);
    expect(find.text('0 / 6'), findsOneWidget);
  });
  for (final lang in seasonLanguages) {
    testWidgets('night panel and Shawwal compact $lang', (t) async {
      t.view.physicalSize = const Size(320, 800);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      SharedPreferences.setMockInitialValues({});
      final p = await SharedPreferences.getInstance();
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ListView(
              children: [
                NightPanel(
                  lang: lang,
                  night: 23,
                  third: '01:12',
                  dawn: '05:00',
                ),
                ShawwalCard(year: 1448, day: 8, prefs: p, lang: lang),
              ],
            ),
          ),
        ),
      );
      expect(find.text(season(lang, 'Last ten nights')), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  }
}
