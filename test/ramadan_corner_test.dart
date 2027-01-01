import 'package:flutter_local_notifications/flutter_local_notifications.dart'
    show AndroidFlutterLocalNotificationsPlugin;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_app/core/services/prefs.dart';
import 'package:islamic_app/core/time/bangladesh_clock.dart';
import 'package:islamic_app/features/home/models/home_city.dart';
import 'package:islamic_app/features/home/services/prayer_calculator.dart';
import 'package:islamic_app/features/ramadan/screens/ramadan_corner_screen.dart';
import 'package:islamic_app/features/ramadan/widgets/ramadan_dashboard_widgets.dart';
import 'package:islamic_app/features/settings/screens/more_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  AndroidFlutterLocalNotificationsPlugin.registerWith();
  testWidgets('Ramadan Corner opens both fasting guides at 320px', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({
      'home_city': 'dhaka',
      'lang': 'bn',
    });
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPrefsProvider.overrideWithValue(prefs),
          appClockProvider.overrideWithValue(
            () => DateTime.utc(2026, 12, 8, 7),
          ),
        ],
        child: const MaterialApp(
          home: RamadanCornerScreen(
            cityName: 'ঢাকা',
            latitude: 23.8103,
            longitude: 90.4125,
            calculation: PrayerCalculation.karachi,
            hanafi: true,
            hijriOffset: 0,
            cities: [_dhaka],
            onCityChanged: _noopCityChanged,
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    for (final (name, heading) in [
      ('fastingVirtues', 'রোজার উদ্দেশ্য'),
      ('fastingBreakers', 'জেনে-শুনে খাওয়া, পান করা বা সহবাস'),
    ]) {
      final entry = find.byKey(Key('open_worship_guide_$name'));
      await tester.scrollUntilVisible(
        entry,
        120,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(entry);
      await tester.pump();
      await tester.tap(entry);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));
      expect(find.byKey(Key('worship_guide_$name')), findsOneWidget);
      expect(find.text(heading), findsOneWidget);
      final details = find.byKey(Key('worship_guide_$name'));
      Navigator.of(tester.element(details)).pop();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 900));
      await tester.pump(const Duration(milliseconds: 900));
      expect(details, findsNothing);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('Ramadan Corner district button changes the timetable location', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'home_city': 'dhaka'});
    final prefs = await SharedPreferences.getInstance();
    const cities = [
      HomeCity(
        id: 'dhaka',
        nameBn: 'ঢাকা',
        nameEn: 'Dhaka',
        lat: 23.8103,
        lng: 90.4125,
      ),
      HomeCity(
        id: 'tangail',
        nameBn: 'টাঙ্গাইল',
        nameEn: 'Tangail',
        lat: 24.2513,
        lng: 89.9167,
      ),
    ];

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPrefsProvider.overrideWithValue(prefs),
          appClockProvider.overrideWithValue(() => DateTime(2026, 12, 4, 12)),
        ],
        child: const MaterialApp(
          home: RamadanCornerScreen(
            cityName: 'ঢাকা',
            latitude: 23.8103,
            longitude: 90.4125,
            calculation: PrayerCalculation.karachi,
            hanafi: true,
            hijriOffset: 0,
            cities: cities,
            onCityChanged: _noopCityChanged,
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));

    final chip = find.byKey(const Key('ramadan_corner_location_chip'));
    final countdown = find.byKey(const Key('ramadan_corner_primary_status'));
    expect(find.byKey(const Key('ramadan_location_panel')), findsNothing);
    expect(
      tester.getRect(chip).left,
      greaterThan(tester.getRect(countdown).left),
    );
    await tester.tap(chip);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('ramadan_change_district')), findsOneWidget);
    expect(find.textContaining('ঢাকা'), findsWidgets);

    await tester.tap(find.byKey(const Key('ramadan_change_district')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('টাঙ্গাইল'), findsOneWidget);

    await tester.tap(find.text('টাঙ্গাইল'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.textContaining('টাঙ্গাইল'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('More Ramadan preview shows real details and opens at 320px', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({'home_city': 'dhaka'});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPrefsProvider.overrideWithValue(prefs),
          appClockProvider.overrideWithValue(
            () => DateTime.utc(2026, 12, 4, 12),
          ),
          homeCitiesProvider.overrideWith((_) => const [_dhaka]),
        ],
        child: MaterialApp(
          builder:
              (context, child) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: const TextScaler.linear(1.3)),
                child: child!,
              ),
          home: const MoreScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final teaser = find.byKey(const Key('more_ramadan_corner'));
    await tester.scrollUntilVisible(
      teaser,
      120,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(
      find.descendant(of: teaser, matching: find.text('সম্ভাব্য শুরু')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: teaser, matching: find.text('ঢাকা')),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
    await tester.tap(teaser);
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('ramadan_corner_dashboard')), findsOneWidget);
    expect(
      find.byKey(const Key('ramadan_corner_primary_status')),
      findsOneWidget,
    );
    expect(find.byKey(const Key('ramadan_fast_tracker')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Ramadan dashboard has timetable details without a fasting completion control',
    (tester) async {
      tester.view.physicalSize = const Size(320, 720);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      SharedPreferences.setMockInitialValues({'home_city': 'dhaka'});
      final prefs = await SharedPreferences.getInstance();
      final start = ramadanStart(DateTime.utc(2026, 12, 4), 0)!;
      final instant = start.add(const Duration(hours: 7));
      final iso = start.toIso8601String().substring(0, 10);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPrefsProvider.overrideWithValue(prefs),
            appClockProvider.overrideWithValue(() => instant),
          ],
          child: const MaterialApp(
            home: RamadanCornerScreen(
              cityName: 'ঢাকা',
              latitude: 23.8103,
              longitude: 90.4125,
              calculation: PrayerCalculation.karachi,
              hanafi: true,
              hijriOffset: 0,
              cities: [_dhaka],
              onCityChanged: _noopCityChanged,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('ইফতার পর্যন্ত বাকি'), findsOneWidget);
      expect(find.byKey(const Key('ramadan_fast_tracker')), findsNothing);
      expect(prefs.containsKey('ramadan_fast_completed_$iso'), isFalse);

      final plum = find.byKey(const Key('design_plum'));
      await tester.scrollUntilVisible(
        plum,
        120,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(plum);
      await tester.pumpAndSettle();
      expect(tester.widget<ChoiceChip>(plum).selected, isTrue);
      final family = find.byKey(const Key('family_sharing'));
      await tester.ensureVisible(family);
      await tester.pumpAndSettle();
      await tester.tap(family);
      await tester.pumpAndSettle();
      expect(find.text('ক্যালেন্ডারসহ আমন্ত্রণ'), findsOneWidget);
      expect(find.text('আজকের সময়সহ আমন্ত্রণ'), findsOneWidget);
      await tester.tap(find.text('পরিবারের সঙ্গে শেয়ার'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const Key('ramadan_jump_to_calendar')),
      );
      await tester.pumpAndSettle();
      final calendar = find.byKey(const Key('ramadan_jump_to_calendar'));
      await tester.scrollUntilVisible(
        calendar,
        100,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(calendar);
      await tester.pumpAndSettle();
      final day = find.byKey(const Key('ramadan_calendar_day_1'));
      await tester.ensureVisible(day);
      await tester.pumpAndSettle();
      await tester.tap(day);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('ramadan_day_details_1')), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}

Future<void> _noopCityChanged(HomeCity city) async {}

const _dhaka = HomeCity(
  id: 'dhaka',
  nameBn: 'ঢাকা',
  nameEn: 'Dhaka',
  lat: 23.8103,
  lng: 90.4125,
);
