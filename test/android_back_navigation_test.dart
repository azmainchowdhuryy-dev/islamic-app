import 'package:flutter_local_notifications/flutter_local_notifications.dart'
    show AndroidFlutterLocalNotificationsPlugin;
import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:islamic_app/core/services/prefs.dart';
import 'package:islamic_app/core/theme/app_theme.dart';
import 'package:islamic_app/features/hadith/models/hadith.dart';
import 'package:islamic_app/features/hadith/providers/hadith_provider.dart';
import 'package:islamic_app/features/hadith/screens/hadith_dua_screen.dart';
import 'package:islamic_app/features/home/models/home_city.dart';
import 'package:islamic_app/features/quran/screens/short_surahs_screen.dart';
import 'package:islamic_app/shared/widgets/main_shell.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  AndroidFlutterLocalNotificationsPlugin.registerWith();
  TestWidgetsFlutterBinding.ensureInitialized();
  var exits = 0;
  final back = find.byKey(const Key('dua_back_to_folders'));
  final platform =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final home = find.byKey(const Key('home_main_scroll_view'));
  final dua =
      (jsonDecode(File('assets/data/dua.json').readAsStringSync()) as List)
          .cast<Map<String, dynamic>>()
          .where((x) => x['verified'] == true)
          .toList();
  final hadith =
      (jsonDecode(File('assets/data/hadith.json').readAsStringSync()) as List)
          .map((x) => Hadith.fromJson(x as Map<String, dynamic>))
          .where((x) => x.verified)
          .toList();

  setUp(() {
    exits = 0;
    platform.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'SystemNavigator.pop') exits++;
      return null;
    });
  });
  tearDown(
    () => platform.setMockMethodCallHandler(SystemChannels.platform, null),
  );

  Future<void> pump(WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPrefsProvider.overrideWithValue(prefs),
          homeCitiesProvider.overrideWith(
            (ref) => const [
              HomeCity(
                id: 'dhaka',
                nameBn: 'ঢাকা',
                nameEn: 'Dhaka',
                lat: 23.8103,
                lng: 90.4125,
              ),
            ],
          ),
          hadithListProvider.overrideWith((ref) => hadith),
          verifiedDuasProvider.overrideWith((ref) => dua),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          locale: const Locale('bn'),
          supportedLocales: const [Locale('bn'), Locale('en')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: const MainShell(),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
  }

  Future<void> press(WidgetTester tester, Finder item) async {
    await tester.ensureVisible(item);
    await tester.pump();
    await tester.tap(item);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }

  Future<void> nav(WidgetTester tester, int slot) =>
      press(tester, find.byKey(ValueKey('noor-nav-$slot')));
  Future<void> androidBack(WidgetTester tester, {required bool leaves}) async {
    final before = exits;
    await tester.binding.handlePopRoute();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(exits - before, leaves ? 1 : 0);
    expect(tester.takeException(), isNull);
  }

  testWidgets(
    'Only Home exits; Back from the four other root tabs returns Home',
    (tester) async {
      await pump(tester);
      for (final slot in [1, 2, 3, 4]) {
        await nav(tester, slot);
        expect(home, findsNothing);
        await androidBack(tester, leaves: false);
        expect(home, findsOneWidget);
      }
      await androidBack(tester, leaves: true);
    },
  );

  testWidgets('Quran Juz and Page return to the Surah list before Home', (
    tester,
  ) async {
    await pump(tester);
    await nav(tester, 1);
    for (final sub in ['juz', 'page']) {
      await press(tester, find.byKey(ValueKey('quran_tab_$sub')));
      expect(find.byKey(ValueKey('quran_division_${sub}_1')), findsOneWidget);
      await androidBack(tester, leaves: false);
      expect(find.byKey(const ValueKey('quran_surah_1')), findsOneWidget);
    }
    await androidBack(tester, leaves: false);
    expect(home, findsOneWidget);
  });

  testWidgets('Back clears a Quran search before leaving the current view', (
    tester,
  ) async {
    await pump(tester);
    await nav(tester, 1);
    await press(tester, find.byKey(const ValueKey('quran_tab_page')));
    final query = find.byKey(const Key('quran_browse_search'));
    await tester.enterText(query, '30');
    await tester.pump();
    await androidBack(tester, leaves: false);
    expect(tester.widget<TextField>(query).controller!.text, isEmpty);
    expect(find.byKey(const ValueKey('quran_division_page_1')), findsOneWidget);
    await androidBack(tester, leaves: false);
    expect(find.byKey(const ValueKey('quran_surah_1')), findsOneWidget);
  });

  testWidgets('Hadith topic returns to the topic list before Home', (
    tester,
  ) async {
    await pump(tester);
    await nav(tester, 2);
    final topic = find.text(hadith.first.category).first;
    await press(tester, topic);
    expect(find.text('সব বিষয়'), findsOneWidget);
    await androidBack(tester, leaves: false);
    expect(find.text('সব বিষয়'), findsNothing);
    expect(find.text('হাদিসের বিষয়সমূহ'), findsOneWidget);
    await androidBack(tester, leaves: false);
    expect(home, findsOneWidget);
  });

  testWidgets('Dua folder handles Back only on its own tab', (tester) async {
    await pump(tester);
    await nav(tester, 2);
    await press(tester, find.byKey(const Key('noor_dua_tab')));
    final topic = find.text('হিদায়াত ও ঈমান').first;
    await press(tester, topic);
    expect(back, findsOneWidget);
    await androidBack(tester, leaves: false);
    expect(back, findsNothing);

    await press(tester, topic);
    expect(back, findsOneWidget);
    await nav(tester, 3);
    await androidBack(tester, leaves: false);
    expect(home, findsOneWidget);
    // While on Home, even a hidden open Dua folder must not block exit.
    await androidBack(tester, leaves: true);
    await nav(tester, 2);
    expect(back, findsOneWidget);
    await androidBack(tester, leaves: false);
    expect(back, findsNothing);
  });

  testWidgets('More nested destinations return in order before Home', (
    tester,
  ) async {
    await pump(tester);
    await nav(tester, 4);
    final entry = find.text('সব ফিচার');
    await tester.scrollUntilVisible(
      entry,
      110,
      scrollable:
          find
              .descendant(
                of: find.byKey(const Key('more_scroll')),
                matching: find.byType(Scrollable),
              )
              .first,
    );
    await press(tester, entry);
    expect(find.byKey(const Key('all_features_dashboard')), findsOneWidget);
    final library = find.text('হাদিস ও দোয়া');
    await tester.scrollUntilVisible(
      library,
      135,
      scrollable:
          find
              .descendant(
                of: find.byKey(const Key('all_features_scroll')),
                matching: find.byType(Scrollable),
              )
              .first,
    );
    await press(tester, library);
    expect(find.byKey(const Key('noor_library_header')), findsOneWidget);
    await press(tester, find.byKey(const Key('noor_dua_tab')));
    await press(tester, find.text('হিদায়াত ও ঈমান').first);
    expect(back, findsOneWidget);
    await androidBack(tester, leaves: false);
    expect(back, findsNothing);
    expect(find.byKey(const Key('noor_library_header')), findsOneWidget);
    await androidBack(tester, leaves: false);
    expect(find.byKey(const Key('all_features_dashboard')), findsOneWidget);
    await androidBack(tester, leaves: false);
    expect(find.byKey(const Key('more_scroll')), findsOneWidget);
    await androidBack(tester, leaves: false);
    expect(home, findsOneWidget);
  });

  testWidgets('Tasbih picker closes before Back returns to Home', (
    tester,
  ) async {
    await pump(tester);
    await nav(tester, 3);
    await press(tester, find.byKey(const Key('select_tasbih_button')));
    expect(find.byKey(const Key('tasbih_selection_title')), findsOneWidget);
    await androidBack(tester, leaves: false);
    expect(find.byKey(const Key('tasbih_selection_title')), findsNothing);
    await androidBack(tester, leaves: false);
    expect(home, findsOneWidget);
  });

  testWidgets('Calendar opened from Home returns to Home', (tester) async {
    // The standalone calendar reads its own bundled cities via the asset
    // channel. Resolve real I/O before pumping the simulated route transition.
    await tester.runAsync(loadPrayerCountries);
    await pump(tester);
    await press(tester, find.byKey(const Key('home_open_prayer_calendar')));
    expect(
      find.byKey(const Key('prayer_calendar_scroll_view')),
      findsOneWidget,
    );
    await androidBack(tester, leaves: false);
    expect(find.byKey(const Key('home_main_scroll_view')), findsOneWidget);
  });

  testWidgets('Surah reader Back returns to Quran catalog', (tester) async {
    await pump(tester);
    await nav(tester, 1);
    final navigator = Navigator.of(
      tester.element(find.byKey(const Key('quran_browse_scroll'))),
    );
    navigator.push<void>(
      MaterialPageRoute<void>(
        builder:
            (_) => const ShortSurahDetailScreen(
              openedFromCatalog: true,
              surah: ShortSurah(
                number: 1,
                nameBn: 'আল ফাতিহা',
                nameAr: 'الفاتحة',
                ayahCount: 1,
                verses: [
                  ShortSurahVerse(
                    number: 1,
                    arabic: 'بِسْمِ اللَّهِ',
                    translation: 'আল্লাহর নামে',
                    translationNotes: '',
                  ),
                ],
              ),
            ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byKey(const Key('quran_reader_scaffold')), findsOneWidget);
    await androidBack(tester, leaves: false);
    expect(find.byKey(const Key('quran_browse_scroll')), findsOneWidget);
  });
}
