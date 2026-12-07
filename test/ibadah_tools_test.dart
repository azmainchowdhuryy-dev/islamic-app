import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_app/core/services/prefs.dart';
import 'package:islamic_app/core/time/bangladesh_clock.dart';
import 'package:islamic_app/features/settings/screens/ibadah_tools_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

Finder _nameSubtitleFinder() => find.byWidgetPredicate(
  (widget) => widget is Text && (widget.data ?? '').contains(' • '),
  description: 'Allah name subtitles',
);

Future<SharedPreferences> _prefs() async {
  SharedPreferences.setMockInitialValues({});
  return SharedPreferences.getInstance();
}

Future<void> _pumpSection(
  WidgetTester tester,
  SharedPreferences prefs,
  IbadahToolsSection section,
) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [sharedPrefsProvider.overrideWithValue(prefs)],
      child: MaterialApp(home: IbadahToolsScreen(section: section)),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('My Amal overview opens both trackers and names', (tester) async {
    final prefs = await _prefs();
    await _pumpSection(tester, prefs, IbadahToolsSection.all);
    expect(find.text('আমার আমল'), findsOneWidget);
    final routes = {
      'ibadah_overview_prayer': 'prayer_tracker_dashboard',
      'ibadah_overview_amal': 'amal_tracker_dashboard',
      'ibadah_overview_names': 'asma_names_library',
    };
    for (final route in routes.entries) {
      final tile = find.byKey(Key(route.key));
      await tester.ensureVisible(tile);
      await tester.pumpAndSettle();
      await tester.tap(tile);
      await tester.pumpAndSettle();
      final page = find.byKey(Key(route.value));
      expect(page, findsOneWidget);
      if (route.key == 'ibadah_overview_prayer') {
        await tester.tap(find.byKey(const Key('prayer_tracker_fajr')));
        await tester.pumpAndSettle();
        expect(find.text('১ / ৫'), findsOneWidget);
      }
      Navigator.of(tester.element(page)).pop();
      await tester.pumpAndSettle();
      expect(find.text('১ / ৫'), findsOneWidget);
    }
  });

  testWidgets('malformed saved tracker and favorite values are ignored', (
    tester,
  ) async {
    final now = bangladeshCalendarDate(DateTime.now());
    final dateKey =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    SharedPreferences.setMockInitialValues({
      'prayer_tracker_$dateKey': ['fajr', 'not-a-prayer'],
      'daily_amal_$dateKey': ['quran', 'not-an-amal'],
      'asma_favorites': ['2', 'not-a-number', '0', '100'],
    });
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPrefsProvider.overrideWithValue(prefs)],
        child: const MaterialApp(home: IbadahToolsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('১ / ৫'), findsOneWidget);
    expect(find.text('১ / ৬'), findsOneWidget);
    final names = find.byKey(const Key('ibadah_overview_names'));
    await tester.ensureVisible(names);
    await tester.pumpAndSettle();
    await tester.tap(names);
    await tester.pumpAndSettle();
    expect(find.text('প্রিয় • ১'), findsOneWidget);
  });

  testWidgets('Other prayers are separate, saved, and reset for the next day', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    var now = DateTime.utc(2026, 12, 7, 12);
    const today = '2026-12-07';
    SharedPreferences.setMockInitialValues({
      'prayer_tracker_$today': ['fajr'],
      'additional_prayer_tracker_$today': ['witr', 'invalid'],
    });
    final prefs = await SharedPreferences.getInstance();
    Future<void> open() async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPrefsProvider.overrideWithValue(prefs),
            appClockProvider.overrideWithValue(() => now),
          ],
          child: const MaterialApp(
            home: IbadahToolsScreen(section: IbadahToolsSection.prayers),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    await open();
    expect(find.text('১ / ৫'), findsOneWidget);
    final taha = find.byKey(const Key('additional_prayer_tracker_tahajjud'));
    final duha = find.byKey(const Key('additional_prayer_tracker_duha'));
    final witr = find.byKey(const Key('additional_prayer_tracker_witr'));
    final count = find.byKey(const Key('additional_prayer_count'));
    Future<void> reveal(Finder target) async {
      await tester.scrollUntilVisible(
        target,
        110,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(target);
      await tester.pumpAndSettle();
    }

    await reveal(taha);
    expect(find.text('১ / ৩'), findsOneWidget);
    await tester.tap(taha);
    await tester.pumpAndSettle();
    await reveal(duha);
    await tester.tap(duha);
    await tester.pumpAndSettle();
    expect(tester.widget<Text>(count).data, '৩ / ৩');
    expect(prefs.getStringList('prayer_tracker_$today'), ['fajr']);
    expect(
      prefs.getStringList('additional_prayer_tracker_$today'),
      unorderedEquals(['witr', 'tahajjud', 'duha']),
    );

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
    await open();
    await reveal(witr);
    expect(tester.widget<Text>(count).data, '৩ / ৩');
    await tester.tap(witr);
    await tester.pumpAndSettle();
    expect(tester.widget<Text>(count).data, '২ / ৩');

    now = now.add(const Duration(days: 1));
    await tester.pump(const Duration(minutes: 1));
    await tester.pumpAndSettle();
    expect(tester.widget<Text>(count).data, '০ / ৩');
    expect(prefs.getStringList('prayer_tracker_$today'), ['fajr']);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'name search accepts unaccented Arabic and English without hyphens',
    (tester) async {
      final prefs = await _prefs();
      await _pumpSection(tester, prefs, IbadahToolsSection.names);
      final search = find.byKey(const Key('asma_name_search'));
      for (final query in ['ar rahman', 'الرحمن']) {
        await tester.enterText(search, query);
        await tester.pumpAndSettle();
        expect(find.text('Ar-Rahman'), findsOneWidget);
        expect(find.text('পরম করুণাময়'), findsOneWidget);
        expect(find.text('দেখানো হচ্ছে ১ / ৯৯'), findsOneWidget);
      }
      await tester.tap(find.byTooltip('খোঁজ মুছুন'));
      await tester.pumpAndSettle();
      expect(find.text('দেখানো হচ্ছে ৯৯ / ৯৯'), findsOneWidget);
    },
  );

  testWidgets('names favourites persist and sources remain visible at 320px', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final prefs = await _prefs();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPrefsProvider.overrideWithValue(prefs)],
        child: MaterialApp(
          builder:
              (context, child) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: const TextScaler.linear(1.4)),
                child: child!,
              ),
          home: const IbadahToolsScreen(section: IbadahToolsSection.names),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final save = find.byKey(const Key('asma_favorite_1'));
    await tester.scrollUntilVisible(
      save,
      150,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(save);
    await tester.pumpAndSettle();
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(prefs.getStringList('asma_favorites'), ['1']);
    Scrollable.of(tester.element(save)).position.jumpTo(0);
    await tester.pumpAndSettle();
    final favorites = find.text('প্রিয় • ১');
    await tester.ensureVisible(favorites);
    await tester.pumpAndSettle();
    await tester.tap(favorites);
    await tester.pumpAndSettle();
    expect(find.text('দেখানো হচ্ছে ১ / ৯৯'), findsOneWidget);
    final sources = find.byKey(const Key('asma_source_notes'));
    await tester.ensureVisible(sources);
    await tester.pumpAndSettle();
    await tester.tap(sources);
    await tester.pumpAndSettle();
    expect(find.textContaining('সহিহ বুখারি ২৭৩৬'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final (width, scale) in [(400.0, 1.0), (320.0, 1.5)]) {
    testWidgets(
      'Names keeps aligned index and favourite rails at ${width}px × ${scale}',
      (tester) async {
        tester.view.physicalSize = Size(width, 800);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final prefs = await _prefs();
        await tester.pumpWidget(
          ProviderScope(
            overrides: [sharedPrefsProvider.overrideWithValue(prefs)],
            child: MaterialApp(
              builder:
                  (context, child) => MediaQuery(
                    data: MediaQuery.of(
                      context,
                    ).copyWith(textScaler: TextScaler.linear(scale)),
                    child: child!,
                  ),
              home: const IbadahToolsScreen(section: IbadahToolsSection.names),
            ),
          ),
        );
        await tester.pumpAndSettle();
        double rail(String kind, int index) =>
            tester.getCenter(find.byKey(Key('asma_${kind}_$index'))).dx;
        final firstIndex = rail('index', 1);
        final firstFavorite = rail('favorite', 1);
        final search = find.byKey(const Key('asma_name_search'));
        final first = find.byKey(const Key('asma_name_1'));
        expect(
          tester.getTopLeft(search).dx,
          closeTo(tester.getTopLeft(first).dx, 0.01),
        );
        expect(
          tester.getTopRight(search).dx,
          closeTo(tester.getTopRight(first).dx, 0.01),
        );
        final second = find.byKey(const Key('asma_name_2'));
        await tester.scrollUntilVisible(
          second,
          140,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.ensureVisible(second);
        await tester.pumpAndSettle();
        expect(rail('index', 2), closeTo(firstIndex, 0.01));
        expect(rail('favorite', 2), closeTo(firstFavorite, 0.01));
        Scrollable.of(tester.element(second)).position.jumpTo(0);
        await tester.pumpAndSettle();
        await tester.enterText(search, '85');
        await tester.pumpAndSettle();
        final longArabic = find.byKey(const Key('asma_arabic_85'));
        final pronunciation = find.byKey(const Key('asma_pronunciation_85'));
        final meaning = find.byKey(const Key('asma_meaning_85'));
        final arabicWidget = tester.widget<Text>(longArabic);
        expect(arabicWidget.data, 'ذُو الْجَلَالِ وَالْإِكْرَامِ');
        expect(arabicWidget.textDirection, TextDirection.rtl);
        expect(arabicWidget.textAlign, TextAlign.right);
        expect(arabicWidget.maxLines, isNull);
        expect(arabicWidget.overflow, isNot(TextOverflow.ellipsis));
        expect(
          tester.getTopLeft(meaning).dy,
          greaterThan(tester.getTopLeft(pronunciation).dy),
        );
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'prayer tracker screen shows prayer tracking without daily amal',
    (tester) async {
      final prefs = await _prefs();
      await _pumpSection(tester, prefs, IbadahToolsSection.prayers);

      expect(find.text('ইবাদত ট্র্যাকার'), findsOneWidget);
      expect(find.text('পাঁচ ওয়াক্ত নামাজের হিসাব'), findsOneWidget);
      expect(find.text('আজকের আমলের তালিকা'), findsNothing);
      expect(find.text('আল্লাহর সুন্দর নামসমূহ'), findsNothing);
      expect(_nameSubtitleFinder(), findsNothing);
    },
  );

  testWidgets('daily amal screen shows only its own checklist', (tester) async {
    final prefs = await _prefs();
    await _pumpSection(tester, prefs, IbadahToolsSection.dailyAmal);

    expect(find.text('দৈনিক আমল'), findsOneWidget);
    expect(find.text('আজকের আমলের তালিকা'), findsOneWidget);
    expect(find.text('পাঁচ ওয়াক্ত নামাজের হিসাব'), findsNothing);
    expect(find.text('আল্লাহর সুন্দর নামসমূহ'), findsNothing);
    expect(_nameSubtitleFinder(), findsNothing);
  });

  testWidgets(
    'new prayer tracker keeps real saved progress across Dhaka midnight',
    (tester) async {
      SharedPreferences.setMockInitialValues({
        'prayer_tracker_2026-12-06': ['fajr'],
        'prayer_tracker_2026-12-07': ['dhuhr'],
      });
      final prefs = await SharedPreferences.getInstance();
      var instant = DateTime.utc(2026, 12, 6, 17, 59, 30);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPrefsProvider.overrideWithValue(prefs),
            appClockProvider.overrideWithValue(() => instant),
          ],
          child: const MaterialApp(
            home: IbadahToolsScreen(section: IbadahToolsSection.prayers),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('১ / ৫'), findsOneWidget);
      final toggle = find.byKey(const Key('prayer_tracker_fajr'));
      await tester.tap(toggle);
      await tester.pumpAndSettle();
      expect(find.text('০ / ৫'), findsOneWidget);
      expect(prefs.getStringList('prayer_tracker_2026-12-06'), isEmpty);

      instant = DateTime.utc(2026, 12, 6, 18, 0, 30);
      await tester.pump(const Duration(minutes: 1));
      await tester.pumpAndSettle();
      expect(find.text('১ / ৫'), findsOneWidget);
      expect(find.text('৭ ডিসেম্বর, ২০২৬'), findsOneWidget);
      expect(prefs.getStringList('prayer_tracker_2026-12-07'), ['dhuhr']);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'daily Amal dashboard keeps all actions usable at 320px and large text',
    (tester) async {
      tester.view.physicalSize = const Size(320, 720);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      SharedPreferences.setMockInitialValues({
        'daily_amal_2026-12-07': ['quran'],
      });
      final prefs = await SharedPreferences.getInstance();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPrefsProvider.overrideWithValue(prefs),
            appClockProvider.overrideWithValue(
              () => DateTime.utc(2026, 12, 7, 8),
            ),
          ],
          child: MaterialApp(
            builder:
                (context, child) => MediaQuery(
                  data: MediaQuery.of(
                    context,
                  ).copyWith(textScaler: const TextScaler.linear(1.5)),
                  child: child!,
                ),
            home: const IbadahToolsScreen(
              section: IbadahToolsSection.dailyAmal,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('amal_tracker_dashboard')), findsOneWidget);
      expect(find.text('১ / ৬'), findsOneWidget);
      final target = find.byKey(const Key('daily_amal_tracker_istighfar'));
      await tester.ensureVisible(target);
      await tester.pumpAndSettle();
      await tester.tap(target);
      await tester.pumpAndSettle();
      expect(
        prefs.getStringList('daily_amal_2026-12-07'),
        containsAll(['quran', 'istighfar']),
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Allah names screen does not show tracker sections', (
    tester,
  ) async {
    final prefs = await _prefs();
    await _pumpSection(tester, prefs, IbadahToolsSection.names);

    expect(find.text('আল্লাহর ৯৯ নাম'), findsOneWidget);
    expect(find.text('আল্লাহর সুন্দর নামসমূহ'), findsOneWidget);
    expect(find.text('পাঁচ ওয়াক্ত নামাজের হিসাব'), findsNothing);
    expect(find.text('দৈনিক আমল'), findsNothing);
    expect(find.text('দেখানো হচ্ছে ৯৯ / ৯৯'), findsOneWidget);
    final lastName = find.byKey(const Key('asma_name_99'));
    await tester.scrollUntilVisible(
      lastName,
      500,
      maxScrolls: 45,
      scrollable: find.byType(Scrollable).first,
    );
    expect(lastName, findsOneWidget);
  });
}
