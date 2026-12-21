import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../lib/features/quran/screens/short_surahs_screen.dart';

void main() {
  testWidgets(
    'Quran adapts catalog columns and preserves resume and filtered tabs',
    (tester) async {
      SharedPreferences.setMockInitialValues({
        'noor_quran_last_location': '1:3',
        'noor_quran_read_surahs': ['1'], // old false completion
        'quran_activity_ayahs': ['1:1', '1:2', '1:3'],
      });
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 720);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(const MaterialApp(home: ShortSurahsScreen()));
      await tester.pumpAndSettle();

      final resume = tester.widget<Text>(
        find.byKey(const Key('quran_resume_location')),
      );
      expect(resume.data, contains('Ayah 3'));
      final first = find.byKey(const Key('quran_surah_1'));
      final second = find.byKey(const Key('quran_surah_2'));
      expect(find.byKey(const Key('quran_surah_read_1')), findsNothing);
      expect(
        tester.getTopLeft(first).dy,
        lessThan(tester.getTopLeft(second).dy),
      );
      expect(tester.getTopLeft(first).dx, tester.getTopLeft(second).dx);
      tester.view.physicalSize = const Size(410, 820);
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(first).dy, tester.getTopLeft(second).dy);
      expect(tester.getTopLeft(first).dx, isNot(tester.getTopLeft(second).dx));

      await tester.enterText(
        find.byKey(const Key('quran_browse_search')),
        'Baqarah',
      );
      await tester.pumpAndSettle();
      expect(first, findsNothing);
      expect(second, findsOneWidget);

      await tester.tap(find.byKey(const Key('quran_tab_juz')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('quran_division_juz_1')), findsOneWidget);

      await tester.tap(find.byKey(const Key('quran_tab_page')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('quran_division_page_1')), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
