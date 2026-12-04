import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_app/core/services/prefs.dart';
import 'package:islamic_app/core/time/bangladesh_clock.dart';
import 'package:islamic_app/features/home/models/home_city.dart';
import 'package:islamic_app/features/home/services/prayer_calculator.dart';
import 'package:islamic_app/features/ramadan/screens/ramadan_corner_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('Ramadan Corner district button changes the timetable location',
      (tester) async {
    SharedPreferences.setMockInitialValues({'home_city': 'dhaka'});
    final prefs = await SharedPreferences.getInstance();
    HomeCity? selectedCity;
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

    await tester.pumpWidget(ProviderScope(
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
    ));
    await tester.pump(const Duration(milliseconds: 100));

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
}

Future<void> _noopCityChanged(HomeCity city) async {}
