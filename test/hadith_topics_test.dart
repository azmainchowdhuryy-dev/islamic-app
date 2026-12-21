import 'dart:convert';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_app/core/services/prefs.dart';
import 'package:islamic_app/features/hadith/models/hadith.dart';
import 'package:islamic_app/features/hadith/providers/hadith_provider.dart';
import 'package:islamic_app/features/hadith/screens/hadith_dua_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

late List<Hadith> _hadithFixture;
late List<Map<String, dynamic>> _duaFixture;

void main() {
  setUpAll(() {
    _hadithFixture =
        (jsonDecode(File('assets/data/hadith.json').readAsStringSync()) as List)
            .map((item) => Hadith.fromJson(item as Map<String, dynamic>))
            .where((item) => item.verified)
            .toList();

    _duaFixture =
        (jsonDecode(File('assets/data/dua.json').readAsStringSync()) as List)
            .cast<Map<String, dynamic>>()
            .where((item) => item['verified'] == true)
            .toList();
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  Future<void> pumpScreen(WidgetTester tester, HadithDuaSection section) async {
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPrefsProvider.overrideWithValue(prefs),
          hadithListProvider.overrideWith((ref) => _hadithFixture),
          verifiedDuasProvider.overrideWith((ref) => _duaFixture),
        ],
        child: MaterialApp(home: HadithDuaScreen(section: section)),
      ),
    );
    // Both providers are overridden with fixtures, so two bounded frames
    // are enough to render their data without waiting for an animation to settle.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
  }

  testWidgets('Combined Hadith and Dua view keeps both collections', (
    tester,
  ) async {
    await pumpScreen(tester, HadithDuaSection.all);

    expect(find.text('হাদিসের বিষয়সমূহ'), findsOneWidget);
    expect(find.byKey(const Key('noor_library_header')), findsOneWidget);
    expect(find.text('Noori'), findsOneWidget);
    expect(find.text('Quran & Prayer Times'), findsOneWidget);
    expect(find.byKey(const Key('noor_library_search')), findsOneWidget);
    expect(find.byKey(const Key('noor_library_daily_hadith')), findsOneWidget);
    expect(find.text('জনপ্রিয় হাদিস'), findsOneWidget);
    await tester.tap(find.byKey(const Key('noor_dua_tab')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('দোয়ার বিষয়সমূহ'), findsOneWidget);
    expect(find.text('হাদিসের বিষয়সমূহ'), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
    await pumpScreen(tester, HadithDuaSection.dua);
    expect(find.text('দোয়ার বিষয়সমূহ'), findsOneWidget);
    expect(find.text('110টি দোয়া'), findsOneWidget);
    expect(find.text('সকাল-সন্ধ্যা'), findsOneWidget);
    // The rotating daily dua may share the topic folder's title.
    expect(find.widgetWithText(ListTile, 'হিদায়াত ও ঈমান'), findsOneWidget);
    final firstTopicFolder = find.byType(ListTile).first;
    await tester.ensureVisible(firstTopicFolder);
    await tester.tap(firstTopicFolder);
    await tester.pump();
    expect(find.text('সব দোয়া'), findsOneWidget);
  });

  testWidgets(
    'Dua folder back stays visible while scrolling and restores topics',
    (tester) async {
      tester.view.physicalSize = const Size(400, 680);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await pumpScreen(tester, HadithDuaSection.dua);
      final categoryCounts = <String, int>{};
      for (final item in _duaFixture) {
        final name = item['category_bn'] as String;
        categoryCounts.update(name, (count) => count + 1, ifAbsent: () => 1);
      }
      final target = categoryCounts.keys.reduce(
        (a, b) => categoryCounts[a]! > categoryCounts[b]! ? a : b,
      );
      final folder = find.widgetWithText(ListTile, target);
      await tester.scrollUntilVisible(
        folder,
        150,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(folder);
      await tester.pumpAndSettle();
      final before = tester.getTopLeft(folder).dy;
      await tester.tap(folder);
      await tester.pumpAndSettle();

      final back = find.byKey(const Key('dua_back_to_folders'));
      expect(find.text('সব দোয়া'), findsOneWidget);
      expect(find.text(target), findsWidgets);
      final backY = tester.getTopLeft(back).dy;
      await tester.drag(find.byType(ListView).first, const Offset(0, -500));
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(back).dy, backY);

      await tester.tap(back);
      await tester.pumpAndSettle();
      expect(back, findsNothing);
      expect(tester.getTopLeft(folder).dy, closeTo(before, 1));

      await tester.tap(folder);
      await tester.pumpAndSettle();
      expect(back, findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(back, findsNothing);
      expect(folder, findsOneWidget);
    },
  );

  testWidgets('Combined library Dua folders have the same back control', (
    tester,
  ) async {
    await pumpScreen(tester, HadithDuaSection.all);
    await tester.tap(find.byKey(const Key('noor_dua_tab')));
    await tester.pumpAndSettle();
    final topic = find.widgetWithText(InkWell, 'হিদায়াত ও ঈমান');
    await tester.ensureVisible(topic);
    await tester.tap(topic);
    await tester.pumpAndSettle();
    final back = find.byKey(const Key('dua_back_to_folders'));
    expect(back, findsOneWidget);
    await tester.tap(back);
    await tester.pumpAndSettle();
    expect(back, findsNothing);
    expect(topic, findsOneWidget);
  });

  testWidgets('Hadith tab contains no Dua section', (tester) async {
    await pumpScreen(tester, HadithDuaSection.hadith);

    expect(find.text('হাদিসের বিষয়সমূহ'), findsOneWidget);
    expect(find.text('197টি হাদিস'), findsOneWidget);
    expect(find.text('দোয়ার বিষয়সমূহ'), findsNothing);
  });

  testWidgets('Dua tab contains no Hadith section', (tester) async {
    await pumpScreen(tester, HadithDuaSection.dua);

    expect(find.text('দোয়ার বিষয়সমূহ'), findsOneWidget);
    expect(find.text('110টি দোয়া'), findsOneWidget);
    expect(find.text('হাদিসের বিষয়সমূহ'), findsNothing);
  });

  testWidgets('Dedicated Hadith route can search and reopen a bookmark', (
    tester,
  ) async {
    await pumpScreen(tester, HadithDuaSection.hadith);
    expect(find.byKey(const Key('noor_top_hadith')), findsOneWidget);
    expect(find.byKey(const Key('noor_library_daily_hadith')), findsOneWidget);
    expect(find.byKey(const Key('noor_dua_tab')), findsNothing);
    await tester.enterText(
      find.byKey(const Key('noor_library_search')),
      'intended',
    );
    await tester.pump();
    expect(find.text('Sahih al-Bukhari · সহিহ আল-বুখারি ১'), findsOneWidget);
    await tester.tap(find.byTooltip('বুকমার্ক').first);
    await tester.pump();
    expect(
      (await SharedPreferences.getInstance()).getStringList(
        'noor_saved_hadith_ids',
      ),
      contains('bukhari-1'),
    );
    await tester.enterText(find.byKey(const Key('noor_library_search')), '');
    await tester.tap(find.byTooltip('সেভ করা হাদিস'));
    await tester.pump();
    final result = find.text('Sahih al-Bukhari · সহিহ আল-বুখারি ১');
    expect(result, findsOneWidget);
    await tester.tap(result);
    await tester.pumpAndSettle();
    expect(find.text(_hadithFixture.first.arabicText), findsOneWidget);
    expect(find.textContaining('সহিহ আল-বুখারি ১'), findsOneWidget);
  });

  testWidgets(
    'Dedicated Dua route searches, bookmarks and opens sourced detail',
    (tester) async {
      await pumpScreen(tester, HadithDuaSection.dua);
      expect(find.byKey(const Key('noor_top_dua')), findsOneWidget);
      expect(find.byKey(const Key('noor_top_daily_dua')), findsOneWidget);
      expect(find.byKey(const Key('noor_hadith_tab')), findsNothing);
      await tester.enterText(
        find.byKey(const Key('noor_library_search')),
        'আয়াতুল কুরসি',
      );
      await tester.pump();
      final ayatulKursi = find.widgetWithText(ListTile, 'আয়াতুল কুরসি').first;
      await tester.tap(
        find.descendant(of: ayatulKursi, matching: find.byTooltip('বুকমার্ক')),
      );
      await tester.pump();
      expect(
        (await SharedPreferences.getInstance()).getStringList(
          'noor_saved_dua_ids',
        ),
        contains('quran-2-255-adhkar'),
      );
      await tester.enterText(find.byKey(const Key('noor_library_search')), '');
      await tester.tap(find.byTooltip('সেভ করা দোয়া'));
      await tester.pump();
      expect(find.widgetWithText(ListTile, 'আয়াতুল কুরসি'), findsOneWidget);
      await tester.tap(find.widgetWithText(ListTile, 'আয়াতুল কুরসি'));
      await tester.pumpAndSettle();
      expect(
        find.text(_duaFixture.first['arabic_text'] as String),
        findsOneWidget,
      );
      expect(find.textContaining('সূরা আল-বাকারা, ২:২৫৫'), findsOneWidget);
    },
  );

  testWidgets('Morning and evening dua section filters the correct records', (
    tester,
  ) async {
    await pumpScreen(tester, HadithDuaSection.morningEveningDua);
    expect(find.text('সকাল-সন্ধ্যার দোয়া'), findsOneWidget);
    expect(find.text('সকাল-সন্ধ্যা'), findsOneWidget);
    expect(find.text('22টি দোয়া'), findsOneWidget);
    expect(find.text('84টি দোয়া'), findsNothing);
  });

  testWidgets('Daily dua section shows only relevant topic folders', (
    tester,
  ) async {
    await pumpScreen(tester, HadithDuaSection.dailyDua);
    expect(find.text('দৈনন্দিন ব্যবহার'), findsOneWidget);
    expect(find.text('দোয়ার বিষয়সমূহ'), findsOneWidget);
    expect(find.text('রিজিক ও কল্যাণ'), findsOneWidget);
    expect(find.text('হিদায়াত ও ঈমান'), findsOneWidget);
    expect(find.text('সকাল-সন্ধ্যা'), findsNothing);
    final firstTopicFolder = find.byType(ListTile).first;
    await tester.tap(firstTopicFolder);
    await tester.pump();
    expect(find.text('সব দোয়া'), findsOneWidget);
  });
}
