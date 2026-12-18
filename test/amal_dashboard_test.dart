import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:islamic_app/core/time/bangladesh_clock.dart';
import 'package:islamic_app/features/settings/models/amal_summary.dart';
import 'package:islamic_app/features/settings/screens/amal_dashboard.dart';
import 'package:islamic_app/features/home/models/home_city.dart';

void main() {
  final now = DateTime.utc(2026, 12, 19, 10, 37);
  Future<SharedPreferences> seed() async {
    SharedPreferences.setMockInitialValues({
      'prayer_tracker_2026-12-19': ['fajr', 'asr', 'dhuhr', 'fajr', 'unknown'],
      'prayer_tracker_2026-12-13': ['fajr'],
      'prayer_tracker_2026-12-12': ['asr'],
      'prayer_tracker_2026-11-19': ['asr'],
      'daily_amal_2026-12-19': ['quran', 'morning', 'evening'],
      'quran_activity_ayahs_2026-12-19': ['1:1'],
      'quran_activity_ayahs_2026-12-15': ['1:2'],
      'jamaat_dhaka_fajr': 345,
      'jamaat_dhaka_maghrib': 1050,
      'jamaat_dhaka_isha': 1170,
      'jamaat_other_isha': 1060,
    });
    return SharedPreferences.getInstance();
  }

  test(
    'date window, unique prayers, Quran and dhikr days, city and next congregation',
    () async {
      final prefs = await seed();
      final local = bangladeshWallClock(now);
      final week = AmalSummary(prefs, 'dhaka', local, 7);
      expect(week.prayers, [1, 0, 0, 0, 0, 0, 3]);
      expect(week.total, 4);
      expect(week.dhikrDays, 1);
      expect(week.quranDays, 2);
      expect(week.next, 3);
      expect(week.tomorrow, false);
      expect(AmalSummary(prefs, 'dhaka', local, 30).total, 5);
      expect(AmalSummary(prefs, 'other', local, 7).next, 4);
      expect(AmalSummary(prefs, 'empty', local, 7).next, isNull);
      final afterIsha = AmalSummary(
        prefs,
        'dhaka',
        DateTime.utc(2026, 12, 19, 19, 30),
        1,
      );
      expect(afterIsha.next, 0);
      expect(afterIsha.tomorrow, true);
    },
  );

  testWidgets('small screen and large text keep unsaved times editable', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 650);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      MaterialApp(
        builder:
            (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: const TextScaler.linear(1.35)),
              child: child!,
            ),
        home: AmalDashboard(
          prefs: prefs,
          bn: true,
          city: const HomeCity(
            id: 'dhaka',
            nameBn: 'ঢাকা',
            nameEn: 'Dhaka',
            lat: 23.8,
            lng: 90.4,
          ),
          now: () => now,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('০/৩৫'), findsOneWidget);
    final fajr = find.byKey(const Key('amal_jamaat_fajr'));
    await tester.scrollUntilVisible(
      fajr,
      160,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(fajr);
    await tester.pumpAndSettle();
    await tester.tap(fajr);
    await tester.pumpAndSettle();
    expect(find.byType(TimePickerDialog), findsOneWidget);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
    expect(prefs.getInt('jamaat_dhaka_fajr'), 16 * 60 + 37);
    expect(tester.takeException(), isNull);
  });

  for (final bn in [true, false]) {
    testWidgets('open card, switch period, remove time and return, bn=$bn', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final prefs = await seed();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appClockProvider.overrideWithValue(() => now),
            homeCitiesProvider.overrideWith(
              (ref) async => [
                const HomeCity(
                  id: 'dhaka',
                  nameBn: 'ঢাকা',
                  nameEn: 'Dhaka',
                  lat: 23.8,
                  lng: 90.4,
                ),
              ],
            ),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: ListView(children: [AmalCard(prefs: prefs, bn: bn)]),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining(bn ? '৫:৩০' : '5:30'), findsOneWidget);
      await tester.tap(find.byKey(const Key('more_amal_dashboard')));
      await tester.pumpAndSettle();
      expect(find.text(bn ? '৪/৩৫' : '4/35'), findsOneWidget);
      await tester.tap(find.byKey(const Key('amal_range_30')));
      await tester.pumpAndSettle();
      expect(find.text(bn ? '৫/১৫০' : '5/150'), findsOneWidget);
      final row = find.byKey(const Key('amal_jamaat_maghrib'));
      await tester.ensureVisible(row);
      await tester.pumpAndSettle();
      await tester.tap(row);
      await tester.pumpAndSettle();
      await tester.tap(find.text(bn ? 'সময় মুছে দিন' : 'Remove time'));
      await tester.pumpAndSettle();
      expect(prefs.containsKey('jamaat_dhaka_maghrib'), false);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.textContaining(bn ? '৭:৩০' : '7:30'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
