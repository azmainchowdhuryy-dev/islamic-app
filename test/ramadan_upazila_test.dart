import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_app/core/localization/bn_digits.dart';
import 'package:islamic_app/core/services/prefs.dart';
import 'package:islamic_app/core/time/bangladesh_clock.dart';
import 'package:islamic_app/features/home/models/home_city.dart';
import 'package:islamic_app/features/home/services/prayer_calculator.dart';
import 'package:islamic_app/features/ramadan/models/ramadan_upazila.dart';
import 'package:islamic_app/features/ramadan/screens/ramadan_corner_screen.dart';
import 'package:islamic_app/features/ramadan/widgets/ramadan_dashboard_widgets.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _tangail = HomeCity(
  id: 'tangail',
  nameBn: 'টাঙ্গাইল',
  nameEn: 'Tangail',
  lat: 24.2513,
  lng: 89.9167,
);
const _mirzapur = RamadanUpazila(
  id: 'BD30930066',
  districtId: 'tangail',
  nameBn: 'মির্জাপুর',
  nameEn: 'Mirzapur',
  lat: 24.118,
  lng: 90.107,
);
const _savar = RamadanUpazila(
  id: 'savar-test',
  districtId: 'dhaka',
  nameBn: 'সাভার',
  nameEn: 'Savar',
  lat: 23.85,
  lng: 90.25,
);
Future<void> _keepDistrict(HomeCity _) async {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Bundled Ramadan location data covers all Noor districts', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final rows = await container.read(ramadanUpazilasProvider.future);
    final districts = await container.read(homeCitiesProvider.future);
    expect(rows, hasLength(495));
    expect(rows.map((row) => row.id).toSet(), hasLength(495));
    expect(
      rows.map((row) => row.districtId).toSet(),
      districts
          .where(
            (city) => city.countryCode == 'BD' && city.parentDistrictId == null,
          )
          .map((city) => city.id)
          .toSet(),
    );
    expect(
      rows.singleWhere((row) => row.id == _mirzapur.id).lat,
      _mirzapur.lat,
    );
    for (final row in rows) {
      expect(row.nameBn, isNotEmpty);
      expect(row.nameEn, isNotEmpty);
      expect(row.lat, inInclusiveRange(20, 27));
      expect(row.lng, inInclusiveRange(87, 93));
    }
    final data =
        jsonDecode(await rootBundle.loadString('assets/data/upazilas_bd.json'))
            as Map;
    expect(data['source']['license'], 'CC BY 4.0');
  });

  testWidgets(
    'Ramadan upazila filters by district, recalculates and is restored',
    (tester) async {
      tester.view.physicalSize = const Size(400, 950);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      SharedPreferences.setMockInitialValues({'home_city': 'tangail'});
      final prefs = await SharedPreferences.getInstance();
      final now = DateTime.utc(2026, 12, 7, 5);
      Future<void> open() async {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              appClockProvider.overrideWithValue(() => now),
              sharedPrefsProvider.overrideWithValue(prefs),
              ramadanUpazilasProvider.overrideWith(
                (_) => const [_mirzapur, _savar],
              ),
            ],
            child: MaterialApp(
              home: RamadanCornerScreen(
                cityName: 'টাঙ্গাইল',
                latitude: _tangail.lat,
                longitude: _tangail.lng,
                calculation: PrayerCalculation.karachi,
                hanafi: true,
                hijriOffset: 0,
                cities: [_tangail],
                onCityChanged: _keepDistrict,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      String iftarFor(double lat, double lon) {
        final firstRamadanDay = ramadanStart(bangladeshWallClock(now), 0)!;
        final t =
            DailyPrayerTimes.calculate(
              latitude: lat,
              longitude: lon,
              date: firstRamadanDay,
              hanafi: true,
              method: PrayerCalculation.karachi,
            ).maghrib;
        final h = (t.hour % 12 == 0 ? 12 : t.hour % 12).toString().padLeft(
          2,
          '0',
        );
        final m = t.minute.toString().padLeft(2, '0');
        return '${localizeDigits('$h:$m', 'bn')} PM';
      }

      final districtTime = iftarFor(_tangail.lat, _tangail.lng);
      final upazilaTime = iftarFor(_mirzapur.lat, _mirzapur.lng);
      expect(upazilaTime, isNot(districtTime));
      await open();
      expect(find.text(districtTime), findsWidgets);
      final chip = find.byKey(const Key('ramadan_corner_location_chip'));
      await tester.tap(chip);
      await tester.pumpAndSettle();
      final picker = find.byKey(const Key('ramadan_change_upazila'));
      await tester.tap(picker);
      await tester.pumpAndSettle();
      final popup = find.byKey(const Key('ramadan_location_picker'));
      expect(popup, findsOneWidget);
      expect(
        find.descendant(of: popup, matching: find.text('টাঙ্গাইল')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: popup, matching: find.text('১টি উপজেলা')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('ramadan_location_selected')),
        findsOneWidget,
      );
      // Check that the picker shrinks cleanly when the keyboard uses space.
      tester.view.viewInsets = const FakeViewPadding(bottom: 360);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      tester.view.resetViewInsets();
      await tester.pumpAndSettle();
      expect(find.text('সাভার'), findsNothing);
      await tester.enterText(
        find.byKey(const Key('ramadan_location_search')),
        'Mirzapur',
      );
      await tester.pump();
      await tester.tap(find.text('মির্জাপুর'));
      await tester.pumpAndSettle();
      expect(find.text(upazilaTime), findsWidgets);
      expect(prefs.getString('ramadan_upazila_tangail'), _mirzapur.id);
      expect(prefs.getString('home_city'), 'tangail');

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      await open();
      expect(
        find.descendant(of: chip, matching: find.text('মির্জাপুর')),
        findsOneWidget,
      );
      expect(find.text(upazilaTime), findsWidgets);
      await tester.tap(chip);
      await tester.pumpAndSettle();
      await tester.tap(picker);
      await tester.pumpAndSettle();
      await tester.tap(find.text('শুধু জেলা'));
      await tester.pumpAndSettle();
      expect(prefs.getString('ramadan_upazila_tangail'), isNull);
      expect(find.text(districtTime), findsWidgets);
      expect(tester.takeException(), isNull);
    },
  );
}
