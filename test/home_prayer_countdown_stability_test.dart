import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_app/core/services/prefs.dart';
import 'package:islamic_app/core/time/bangladesh_clock.dart';
import 'package:islamic_app/features/hadith/providers/hadith_provider.dart';
import 'package:islamic_app/features/home/models/home_city.dart';
import 'package:islamic_app/features/home/screens/home_screen.dart';
import 'package:islamic_app/features/home/services/prayer_calculator.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  const dhaka = HomeCity(
    id: 'dhaka',
    nameBn: 'ঢাকা',
    nameEn: 'Dhaka',
    lat: 23.8103,
    lng: 90.4125,
  );

  for (final (language, width, scale) in [
    ('bn', 400.0, 1.0),
    ('bn', 320.0, 1.0),
    ('bn', 320.0, 2.0),
    ('en', 320.0, 1.5),
  ]) {
    testWidgets(
      'Prayer hero stays fixed on $width px with $language at ${scale}x text',
      (tester) async {
        tester.view.physicalSize = Size(width, 1600);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        SharedPreferences.setMockInitialValues({'lang': language});
        final prefs = await SharedPreferences.getInstance();
        var instant = DateTime.utc(2026, 12, 8, 4);
        final prayers = DailyPrayerTimes.calculate(
          latitude: dhaka.lat,
          longitude: dhaka.lng,
          date: bangladeshWallClock(instant),
          hanafi: true,
          method: PrayerCalculation.karachi,
        );
        final dhuhrUtc = prayers.dhuhr.subtract(const Duration(hours: 6));

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              sharedPrefsProvider.overrideWithValue(prefs),
              appClockProvider.overrideWithValue(() => instant),
              homeCitiesProvider.overrideWith((ref) => const [dhaka]),
              prayerCountriesProvider.overrideWith(
                (ref) async => const [
                  PrayerCountry('BD', 'বাংলাদেশ', 'Bangladesh', [dhaka]),
                ],
              ),
              hadithListProvider.overrideWith((ref) => const []),
            ],
            child: MaterialApp(
              builder:
                  (context, child) => MediaQuery(
                    data: MediaQuery.of(
                      context,
                    ).copyWith(textScaler: TextScaler.linear(scale)),
                    child: child!,
                  ),
              home: const HomeScreen(),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 50));

        final hero = find.byKey(const Key('next_prayer_arc'));
        final prayer = find.byKey(const Key('next_prayer_name'));
        final duration = find.byKey(const Key('next_prayer_countdown'));
        final schedule = find.byKey(const Key('home_prayer_times_card'));
        final initialSize = tester.getSize(hero);
        final initialScheduleTop = tester.getTopLeft(schedule).dy;
        final hours = tester.widget<Text>(duration).data!;

        void expectStable() {
          expect(tester.getSize(hero), initialSize);
          expect(tester.getTopLeft(schedule).dy, initialScheduleTop);
          expect(tester.takeException(), isNull);
        }

        final scheduleBeforeTick = tester.widget(schedule);
        final heroWidthBeforeTick = tester.getSize(duration).width;
        instant = instant.add(const Duration(seconds: 1));
        await tester.pump(const Duration(seconds: 1));
        expect(tester.widget<Text>(duration).data, isNot(hours));
        expect(identical(tester.widget(schedule), scheduleBeforeTick), isTrue);
        expect(tester.getSize(duration).width, heroWidthBeforeTick);
        expectStable();

        instant = dhuhrUtc.subtract(const Duration(minutes: 4, seconds: 30));
        await tester.pump(const Duration(seconds: 1));
        final minutes = tester.widget<Text>(duration).data!;
        expect(minutes, isNot(hours));
        expectStable();

        instant = dhuhrUtc.subtract(const Duration(seconds: 20));
        await tester.pump(const Duration(seconds: 1));
        final seconds = tester.widget<Text>(duration).data!;
        expect(seconds, isNot(minutes));
        expectStable();

        // The automatic second slide now shows the active prohibited period.
        await tester.pump(const Duration(seconds: 3));
        expect(
          tester.widget<Text>(prayer).data,
          language == 'bn' ? 'সালাত নিষিদ্ধের সময়' : 'Prohibited prayer time',
        );
        expect(
          find.text(
            language == 'bn' ? 'দ্বিপ্রহর / জাওয়াল' : 'Midday zenith window',
          ),
          findsOneWidget,
        );
        expectStable();

        // After Dhuhr the second slide is an ordinary prayer ending, with no
        // subtitle. Changing both information and background cannot move it.
        instant = dhuhrUtc.add(const Duration(minutes: 5));
        await tester.pump(const Duration(seconds: 1));
        expect(
          tester.widget<Text>(prayer).data,
          language == 'bn' ? 'যোহর' : 'Dhuhr',
        );
        expectStable();

        if (language == 'en') {
          final initialCard = tester.widget<Container>(hero);
          // Check the named slide even when it is second in the pair. The
          // artwork must follow the countdown label, not the wall clock.
          for (final (start, shown, artwork) in [
            (prayers.fajr, 'Fajr', 'prayer_scene_dawn'),
            (prayers.sunrise, 'Prohibited prayer time', 'prayer_scene_day'),
            (prayers.asr, 'Asr', 'prayer_scene_afternoon'),
            (prayers.maghrib, 'Maghrib', 'prayer_scene_dusk'),
            (prayers.isha, 'Isha', 'prayer_scene_night'),
          ]) {
            instant = start
                .subtract(const Duration(hours: 6))
                .add(const Duration(minutes: 1));
            await tester.pump(const Duration(seconds: 1));
            await tester.pump(const Duration(milliseconds: 500));

            if (tester.widget<Text>(prayer).data != shown) {
              await tester.pump(const Duration(seconds: 5));
              await tester.pump(const Duration(milliseconds: 500));
            }
            expect(tester.widget<Text>(prayer).data, shown);
            expect(find.byKey(ValueKey(artwork)), findsOneWidget);
            expect(
              find.byKey(const Key('prayer_scene_mosque')),
              findsOneWidget,
            );
            final card = tester.widget<Container>(hero);
            expect(card.decoration, initialCard.decoration);
            expect(card.foregroundDecoration, initialCard.foregroundDecoration);
            final tint = tester.widget<DecoratedBox>(
              find.byKey(const Key('prayer_scene_tint')),
            );
            final decoration = tint.decoration as BoxDecoration;
            expect(
              (decoration.gradient! as LinearGradient).colors.first,
              const Color(0xFF061E17),
            );
            expectStable();
          }
        }
      },
    );
  }
}
