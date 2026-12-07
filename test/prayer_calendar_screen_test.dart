import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:islamic_app/features/home/models/home_city.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:islamic_app/core/time/bangladesh_clock.dart';
import 'package:islamic_app/features/calendar/screens/prayer_calendar_screen.dart';
import 'package:islamic_app/features/home/services/prayer_calculator.dart';

Future<void> _waitForCalendar(WidgetTester tester) async {
  final calendar = find.byKey(const Key('calendar_selected_date_label'));
  for (var i = 0; i < 35 && calendar.evaluate().isEmpty; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
    await tester.pump(const Duration(milliseconds: 20));
  }
  expect(calendar, findsOneWidget);
}

void main() {
  setUp(() async {
    AndroidFlutterLocalNotificationsPlugin.registerWith();
    await loadPrayerCountries();
  });

  test('English digits are converted to Bengali digits', () {
    expect(toBanglaDigits('22-11-2026 05:07'), '২২-১১-২০২৬ ০৫:০৭');
  });

  test('non-digit characters remain unchanged', () {
    expect(toBanglaDigits('12:30 PM'), '১২:৩০ PM');
  });

  testWidgets(
    'International calendar labels the selected city, not Bangladesh time',
    (tester) async {
      SharedPreferences.setMockInitialValues({
        'home_city': 'gb_london',
        'lang': 'en',
      });
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: PrayerCalendarScreen(
              clock: () => DateTime.utc(2026, 10, 25, 12),
            ),
          ),
        ),
      );
      await _waitForCalendar(tester);
      expect(find.textContaining('25 October'), findsOneWidget);
      final note = find.byKey(const Key('calendar_calculation_method_note'));
      await tester.scrollUntilVisible(
        note,
        240,
        scrollable: find.descendant(
          of: find.byKey(const Key('prayer_calendar_scroll_view')),
          matching: find.byType(Scrollable),
        ),
      );
      final value = tester.widget<Text>(note).data!;
      expect(value, contains('London local time'));
      expect(value, isNot(contains('Bangladesh time')));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('calendar uses saved calculation method and Shafi Asr setting', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'home_city': 'dhaka',
      'home_calc_method': PrayerCalculation.muslimWorldLeague.index,
      'home_hanafi': false,
    });
    await SharedPreferences.getInstance();

    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: PrayerCalendarScreen())),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('calendar_hijri_adjustment')), findsOneWidget);
    expect(
      find.text('স্থানীয় চাঁদ দেখার ওপর হিজরি তারিখ নির্ভর করে।'),
      findsOneWidget,
    );
    expect(find.textContaining('ইশার শেষ সময় (রাতের অর্ধেক)'), findsOneWidget);
    expect(find.textContaining('ফজরের শেষ সময় (সূর্যোদয়)'), findsOneWidget);

    final expected = DailyPrayerTimes.calculate(
      latitude: 23.8103,
      longitude: 90.4125,
      date: bangladeshCalendarDate(DateTime.now()),
      hanafi: false,
      method: PrayerCalculation.muslimWorldLeague,
    );
    final hour = expected.asr.hour % 12 == 0 ? 12 : expected.asr.hour % 12;
    final expectedAsr = toBanglaDigits(
      '${hour.toString().padLeft(2, '0')}:${expected.asr.minute.toString().padLeft(2, '0')} ${expected.asr.hour < 12 ? 'AM' : 'PM'}',
    );

    expect(
      tester
          .widget<Text>(find.byKey(const Key('calendar_asr_time')))
          .data!
          .replaceAll('\u00A0', ' '),
      expectedAsr,
    );
    final calculationNoteFinder = find.byKey(
      const Key('calendar_calculation_method_note'),
    );
    await tester.scrollUntilVisible(
      calculationNoteFinder,
      240,
      scrollable: find.descendant(
        of: find.byKey(const Key('prayer_calendar_scroll_view')),
        matching: find.byType(Scrollable),
      ),
    );
    final calculationNote = tester.widget<Text>(calculationNoteFinder).data!;
    expect(calculationNote, contains('মুসলিম ওয়ার্ল্ড লীগ'));
    expect(calculationNote, contains('শাফেয়ি'));
  });

  testWidgets(
    'English month selection is usable at 320px and returns to today',
    (tester) async {
      tester.view.physicalSize = const Size(320, 720);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      SharedPreferences.setMockInitialValues({
        'home_city': 'dhaka',
        'lang': 'en',
      });
      await SharedPreferences.getInstance();
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.light(),
          builder:
              (context, child) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: TextScaler.linear(1.3)),
                child: child!,
              ),
          home: const PrayerCalendarScreen(),
        ),
      );
      await _waitForCalendar(tester);
      final date = find.byKey(const Key('calendar_selected_date_label'));
      String visibleDate() => tester.widget<Text>(date).data!;
      final initial = visibleDate();
      final today = bangladeshCalendarDate(DateTime.now());
      final month = DateTime(today.year, today.month + 1);
      await tester.tap(find.byKey(const Key('calendar_next_month')));
      await tester.pumpAndSettle();
      expect(visibleDate(), isNot(initial));
      await tester.tap(find.byKey(const Key('calendar_month_toggle')));
      await tester.pumpAndSettle();
      final chosen = find.byKey(
        Key('calendar_weekday_${month.year}_${month.month}_1'),
      );
      await tester.ensureVisible(chosen);
      await tester.tap(chosen);
      await tester.pumpAndSettle();
      final scroll = find.descendant(
        of: find.byKey(const Key('prayer_calendar_scroll_view')),
        matching: find.byType(Scrollable),
      );
      tester.state<ScrollableState>(scroll).position.jumpTo(0);
      await tester.pumpAndSettle();
      expect(visibleDate(), startsWith('1 '));

      await tester.ensureVisible(find.byKey(const Key('calendar_today')));
      await tester.tap(find.byKey(const Key('calendar_today')));
      await tester.pumpAndSettle();
      expect(visibleDate(), initial);

      await tester.tap(find.byKey(const Key('calendar_month_toggle')));
      await tester.pumpAndSettle();
      expect(find.text('Prayer times'), findsOneWidget);
      final sources = find.text('Sources').first;
      await tester.ensureVisible(sources);
      await tester.tap(sources);
      await tester.pumpAndSettle();
      expect(find.text('Quran, Surah Al-Isra 17:78.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'district selection recalculates times and preserves the chosen district',
    (tester) async {
      SharedPreferences.setMockInitialValues({'home_city': 'dhaka'});
      final prefs = await SharedPreferences.getInstance();
      await tester.pumpWidget(
        const ProviderScope(child: MaterialApp(home: PrayerCalendarScreen())),
      );
      await _waitForCalendar(tester);
      await tester.tap(find.byKey(const Key('calendar_select_district')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('prayer_country_BD')));
      await tester.pumpAndSettle();
      final search = find.byKey(const Key('prayer_location_search'));
      await tester.enterText(search, 'Tangail');
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('prayer_city_tangail')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('prayer_location_confirm')));
      await tester.pumpAndSettle();
      expect(prefs.getString('home_city'), 'tangail');
      final expected = DailyPrayerTimes.calculate(
        latitude: 24.2513,
        longitude: 89.9167,
        date: bangladeshCalendarDate(DateTime.now()),
        hanafi: true,
        method: PrayerCalculation.karachi,
      );
      final hour = expected.asr.hour % 12 == 0 ? 12 : expected.asr.hour % 12;
      final expectedAsr = toBanglaDigits(
        '${hour.toString().padLeft(2, '0')}:${expected.asr.minute.toString().padLeft(2, '0')} ${expected.asr.hour < 12 ? 'AM' : 'PM'}',
      );
      expect(
        tester
            .widget<Text>(find.byKey(const Key('calendar_asr_time')))
            .data!
            .replaceAll('\u00A0', ' '),
        expectedAsr,
      );
      expect(tester.takeException(), isNull);
    },
  );

  for (final (screen, scale, lang) in [
    (const Size(320, 760), 1.4, 'bn'),
    (const Size(430, 900), 1.2, 'en'),
  ]) {
    testWidgets(
      'Calendar grid and clock alignment at ${screen.width}px ($lang)',
      (tester) async {
        tester.view.physicalSize = screen;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        SharedPreferences.setMockInitialValues({
          'home_city': 'dhaka',
          'lang': lang,
        });
        await SharedPreferences.getInstance();
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData.light(),
            builder:
                (context, child) => MediaQuery(
                  data: MediaQuery.of(
                    context,
                  ).copyWith(textScaler: TextScaler.linear(scale)),
                  child: child!,
                ),
            home: const PrayerCalendarScreen(),
          ),
        );
        await _waitForCalendar(tester);
        expect(tester.takeException(), isNull, reason: 'initial calendar');

        final today = bangladeshCalendarDate(DateTime.now());
        final friday = today.subtract(Duration(days: (today.weekday + 2) % 7));
        for (var index = 0; index < 7; index++) {
          final day = friday.add(Duration(days: index));
          final heading = find.byKey(
            ValueKey('calendar_weekday_heading_$index'),
          );
          final cell = find.byKey(
            Key('calendar_weekday_${day.year}_${day.month}_${day.day}'),
          );
          expect(
            tester.getCenter(heading).dx,
            closeTo(tester.getCenter(cell).dx, .2),
          );
          expect(tester.getSize(cell).height, greaterThanOrEqualTo(44));
        }
        final scroll = find.descendant(
          of: find.byKey(const Key('prayer_calendar_scroll_view')),
          matching: find.byType(Scrollable),
        );
        final fajr = find.byKey(const Key('calendar_fajr_time'));
        final asr = find.byKey(const Key('calendar_asr_time'));
        await tester.scrollUntilVisible(asr, 60, scrollable: scroll);
        expect(tester.takeException(), isNull, reason: 'scrolled calendar');
        expect(
          tester.getRect(fajr).right,
          closeTo(tester.getRect(asr).right, .2),
        );
        tester.state<ScrollableState>(scroll).position.jumpTo(0);
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('calendar_open_date_picker')));
        await tester.pumpAndSettle();
        final columns =
            lang == 'bn' ? ['মাস', 'দিন', 'বছর'] : ['Month', 'Day', 'Year'];
        final x =
            columns
                .map((label) => tester.getCenter(find.text(label)).dx)
                .toList();
        expect(x[1] - x[0], closeTo(x[2] - x[1], .2));
        expect(tester.takeException(), isNull);
      },
    );
  }
}
