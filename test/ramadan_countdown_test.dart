import 'package:flutter_local_notifications/flutter_local_notifications.dart'
    show AndroidFlutterLocalNotificationsPlugin;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:islamic_app/core/services/prefs.dart';
import 'package:islamic_app/core/time/bangladesh_clock.dart';
import 'package:islamic_app/features/home/services/prayer_calculator.dart';
import 'package:islamic_app/features/ramadan/screens/ramadan_corner_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_app/features/home/widgets/ramadan_countdown.dart';
import 'package:islamic_app/features/ramadan/widgets/ramadan_dashboard_widgets.dart';
import 'package:islamic_app/core/services/first_run_language.dart';

void main() {
  test('civil dates, manual Hijri adjustment, visibility and handover', () {
    final first = ramadanStart(DateTime.utc(2026, 12, 30), 0)!;
    for (final offset in [-1, 0, 1]) {
      final start = first.subtract(Duration(days: offset));
      for (final n in [1, 2, 7, 41, 45]) {
        final date = start
            .subtract(Duration(days: n))
            .add(const Duration(hours: 23, minutes: 59));
        expect(upcomingRamadan(date, offset), (
          first: start,
          days: n,
          year: 1448,
        ));
      }
      expect(upcomingRamadan(start, offset), isNull);
      expect(
        upcomingRamadan(start.subtract(const Duration(days: 46)), offset),
        isNull,
      );
    }
    expect(upcomingRamadan(DateTime.utc(2026, 12, 30), -1)?.days, 41);
  });
  for (final lang in appLanguages.keys) {
    testWidgets('countdown at 320 px, large text and both actions in $lang', (
      t,
    ) async {
      t.view.physicalSize = const Size(320, 1100);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      var taps = 0;
      for (final days in [41, 2, 1]) {
        await t.pumpWidget(
          MaterialApp(
            locale: Locale(lang),
            supportedLocales: [Locale(lang)],
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            home: Scaffold(
              body: Directionality(
                textDirection: TextDirection.ltr,
                child: MediaQuery(
                  data: const MediaQueryData(
                    textScaler: TextScaler.linear(1.6),
                  ),
                  child: SingleChildScrollView(
                    child: RamadanCountdownCard(
                      lang: lang,
                      city: 'Mirzapur, Tangail',
                      date: (
                        first: DateTime.utc(2027, 2, 9),
                        days: days,
                        year: 1448,
                      ),
                      onLocation: () {},
                      onCalendar: () => taps++,
                      onReminders: () => taps += 10,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await t.pumpAndSettle();
        if (lang == 'bn' && days == 41) {
          expect(find.text('৫ সপ্তাহ ৬ দিন'), findsOneWidget);
          expect(find.textContaining('২০২৭'), findsOneWidget);
        }
        for (final key in ['countdown_calendar', 'countdown_reminders']) {
          final button = find.byKey(Key(key));
          await t.ensureVisible(button);
          await t.pumpAndSettle();
          await t.tap(button);
          await t.pumpAndSettle();
        }
        expect(t.takeException(), isNull);
      }
      expect(taps, 33);
    });
  }

  for (final target in RamadanSection.values) {
    testWidgets('lands on the requested section $target', (t) async {
      AndroidFlutterLocalNotificationsPlugin.registerWith();
      SharedPreferences.setMockInitialValues({'lang': 'bn'});
      final p = await SharedPreferences.getInstance();
      await t.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPrefsProvider.overrideWithValue(p),
            appClockProvider.overrideWithValue(
              () => DateTime.utc(2026, 12, 30),
            ),
          ],
          child: MaterialApp(
            home: RamadanCornerScreen(
              cityName: 'ঢাকা',
              latitude: 23.81,
              longitude: 90.41,
              calculation: PrayerCalculation.karachi,
              hanafi: true,
              hijriOffset: 0,
              cities: const [],
              onCityChanged: (_) async {},
              initialSection: target,
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      if (target == RamadanSection.calendar) {
        expect(
          find.byKey(const Key('ramadan_calendar_day_1')).hitTestable(),
          findsOneWidget,
        );
      } else {
        expect(find.byType(ChoiceChip).first.hitTestable(), findsOneWidget);
      }
    });
  }
}
