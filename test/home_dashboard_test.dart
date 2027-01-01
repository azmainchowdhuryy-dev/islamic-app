import 'package:flutter_local_notifications/flutter_local_notifications.dart'
    show AndroidFlutterLocalNotificationsPlugin;
import 'dart:convert';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:bangla_utilities/bangla_utilities.dart';
import 'package:hijri_date_time/hijri_date_time.dart';
import 'package:islamic_app/core/time/bangladesh_clock.dart';
import 'package:islamic_app/core/theme/app_theme.dart';
import 'package:islamic_app/core/theme/app_colors.dart';
import 'package:islamic_app/core/localization/bn_digits.dart';
import 'package:islamic_app/core/services/prefs.dart';
import 'package:islamic_app/features/hadith/models/hadith.dart';
import 'package:islamic_app/features/hadith/screens/hadith_detail_screen.dart';
import 'package:islamic_app/features/calendar/screens/prayer_calendar_screen.dart';
import 'package:islamic_app/features/settings/screens/ibadah_tools_screen.dart';
import 'package:islamic_app/features/hadith/providers/hadith_provider.dart';
import 'package:islamic_app/features/hadith/screens/hadith_dua_screen.dart';
import 'package:islamic_app/features/home/models/home_city.dart';
import 'package:islamic_app/features/home/screens/tahajjud_guide_screen.dart';
import 'package:islamic_app/features/home/services/prayer_calculator.dart';
import 'package:islamic_app/features/home/widgets/noor_daily_ayah.dart';
import 'package:islamic_app/features/home/widgets/friday_kahf_dialog.dart';
import 'package:islamic_app/shared/widgets/main_shell.dart';
import 'package:islamic_app/shared/widgets/noor_navigation_bar.dart';
import 'package:islamic_app/features/settings/providers/settings_provider.dart';
import 'package:islamic_app/features/tasbih/screens/tasbih_screen.dart';
import 'package:islamic_app/features/quran/screens/short_surahs_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:islamic_app/features/sins_guide/sins_guide_screen.dart';

Future<SharedPreferences> _pumpMainShell(
  WidgetTester tester, {
  DateTime Function()? clock,
  ThemeMode themeMode = ThemeMode.light,
  Map<String, Object> initialPreferences = const {},
  List<Hadith> hadiths = const [],
  Locale? locale,
  List<ShortSurah>? dailyChapters,
  ShortSurah? kahf,
}) async {
  SharedPreferences.setMockInitialValues(initialPreferences);
  final prefs = await SharedPreferences.getInstance();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPrefsProvider.overrideWithValue(prefs),
        appClockProvider.overrideWithValue(clock ?? DateTime.now),
        prayerCountriesProvider.overrideWith(
          (ref) async => [
            PrayerCountry(
              'BD',
              'বাংলাদেশ',
              'Bangladesh',
              await ref.watch(homeCitiesProvider.future),
            ),
          ],
        ),
        homeCitiesProvider.overrideWith(
          (ref) => const [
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
          ],
        ),
        hadithListProvider.overrideWith((ref) => hadiths),
        if (kahf != null)
          fridayKahfReaderProvider(false).overrideWith((ref) async => kahf),
        if (dailyChapters != null)
          dailyAyahChaptersProvider.overrideWith((ref) => dailyChapters),
        verifiedDuasProvider.overrideWith((ref) => <Map<String, dynamic>>[]),
      ],
      child: MaterialApp(
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: themeMode,
        locale: locale,
        supportedLocales: const [Locale('bn'), Locale('en')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: const MainShell(),
      ),
    ),
  );

  final schedule = find.byKey(const Key('home_method_picker'));
  // Home has a live countdown timer, so never use pumpAndSettle here.
  for (var i = 0; i < 20 && schedule.evaluate().isEmpty; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
  expect(schedule, findsOneWidget);
  return prefs;
}

void main() {
  AndroidFlutterLocalNotificationsPlugin.registerWith();
  // Prewarm both catalog assets outside the fake-async widget clock.
  setUp(() async {
    await loadPrayerCountries();
  });
  test('Bangladesh city asset parses into valid unique city records', () {
    final raw =
        jsonDecode(File('assets/data/cities_bd.json').readAsStringSync())
            as List;
    final cities =
        raw
            .map((item) => HomeCity.fromJson(item as Map<String, dynamic>))
            .toList();

    expect(cities, hasLength(64));
    expect(cities.map((city) => city.id).toSet().length, cities.length);
    expect(cities.any((city) => city.id == 'dhaka'), isTrue);
    for (final city in cities) {
      expect(city.lat, inInclusiveRange(-90, 90));
      expect(city.lng, inInclusiveRange(-180, 180));
    }
  });
  testWidgets('Prayer shortcut scrolls to its separate Home dashboard', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 670);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await _pumpMainShell(tester, clock: () => DateTime.utc(2026, 12, 8, 7));

    final home = find.byKey(const Key('home_main_scroll_view'));
    final scrollable =
        find.descendant(of: home, matching: find.byType(Scrollable)).first;
    for (final (id, label, other) in [('prayer', 'নামাজ', 'wudu')]) {
      final shortcut = find.byKey(Key('home_feature_$id'));
      final guide = find.byKey(Key('home_${id}_guide_dashboard'));
      await tester.scrollUntilVisible(shortcut, 160, scrollable: scrollable);
      await Scrollable.ensureVisible(tester.element(shortcut), alignment: .35);
      await tester.pump();
      expect(
        find.descendant(of: shortcut, matching: find.text(label)),
        findsOneWidget,
      );
      final position = tester.state<ScrollableState>(scrollable).position;
      final offset = position.pixels;

      await tester.tap(shortcut.hitTestable());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));
      expect(position.pixels, greaterThan(offset));
      expect(guide.hitTestable(), findsOneWidget);
      expect(
        find.descendant(
          of: guide,
          matching: find.byKey(Key('open_worship_guide_$id')),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: guide,
          matching: find.byKey(Key('open_worship_guide_$other')),
        ),
        findsNothing,
      );
      expect(ModalRoute.of(tester.element(home))!.isFirst, isTrue);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('Home opens sourced prayer and wudu guides', (tester) async {
    await _pumpMainShell(tester, clock: () => DateTime.utc(2026, 12, 8, 7));
    final scrollable =
        find
            .descendant(
              of: find.byKey(const Key('home_main_scroll_view')),
              matching: find.byType(Scrollable),
            )
            .first;
    for (final (name, firstHeading) in [
      ('prayer', 'নামাজ কেন গুরুত্বপূর্ণ?'),
      ('wudu', 'ওজুর মূল ধাপ'),
    ]) {
      final entry = find.byKey(Key('open_worship_guide_$name'));
      await tester.scrollUntilVisible(entry, 150, scrollable: scrollable);
      await tester.ensureVisible(entry);
      await tester.pump();
      await tester.tap(entry);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));
      expect(find.byKey(Key('worship_guide_$name')), findsOneWidget);
      expect(find.text(firstHeading), findsOneWidget);
      final details = find.byKey(Key('worship_guide_$name'));
      Navigator.of(tester.element(details)).pop();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 900));
      await tester.pump(const Duration(milliseconds: 900));
      expect(details, findsNothing);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('Ordinary Friday card opens both guides without a popup', (
    tester,
  ) async {
    const fixture = ShortSurah(
      number: 18,
      nameBn: 'আল-কাহফ',
      nameAr: 'الكهف',
      ayahCount: 1,
      verses: [
        ShortSurahVerse(
          number: 1,
          arabic: 'الحمد لله',
          translation: 'সব প্রশংসা আল্লাহর।',
          translationNotes: '',
        ),
      ],
    );
    await _pumpMainShell(
      tester,
      clock: () => DateTime.utc(2026, 12, 11, 7),
      kahf: fixture,
    );
    final home = find.byKey(const Key('home_main_scroll_view'));
    final scroller =
        find.descendant(of: home, matching: find.byType(Scrollable)).first;
    final darud = find.byKey(const Key('home_friday_darud'));
    await tester.scrollUntilVisible(darud, 150, scrollable: scroller);
    await tester.pump();
    expect(find.text('আজ পবিত্র জুমার দিন'), findsOneWidget);
    expect(find.text('সাপ্তাহিক ঈদ'), findsOneWidget);
    expect(find.text('রমজানের জুমা'), findsNothing);
    expect(find.byKey(const Key('friday_kahf_popup')), findsNothing);
    await tester.tap(darud);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    final detail = find.byKey(const Key('friday_darud_screen'));
    expect(detail, findsOneWidget);
    expect(find.text('সাল্লাল্লাহু আলাইহি ওয়া সাল্লাম'), findsOneWidget);
    Navigator.of(tester.element(detail)).pop();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    await tester.pump(const Duration(milliseconds: 450));
    expect(detail, findsNothing);
    final kahf = find.byKey(const Key('home_friday_kahf'));
    await Scrollable.ensureVisible(tester.element(kahf), alignment: .4);
    await tester.pump();
    expect(kahf.hitTestable(), findsOneWidget);
    await tester.tap(kahf);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    expect(
      tester
          .widget<ShortSurahDetailScreen>(find.byType(ShortSurahDetailScreen))
          .surah
          .number,
      18,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Ramadan Friday has a distinct badge and the card hides on Saturday',
    (tester) async {
      // Dhaka is already Friday while UTC is still Thursday.
      var instant = DateTime.utc(2026, 3, 5, 19);
      await _pumpMainShell(tester, clock: () => instant);
      final home = find.byKey(const Key('home_main_scroll_view'));
      final scroller =
          find.descendant(of: home, matching: find.byType(Scrollable)).first;
      final card = find.byKey(const Key('home_friday_card'));
      await tester.scrollUntilVisible(card, 140, scrollable: scroller);
      expect(find.text('রমজানের জুমা'), findsOneWidget);
      expect(find.text('সাপ্তাহিক ঈদ'), findsOneWidget);
      instant = instant.add(const Duration(days: 1));
      await tester.pump(const Duration(seconds: 1));
      expect(card, findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Friday Kahf waits two full minutes and dismiss persists through restart',
    (tester) async {
      var now = DateTime.utc(2026, 12, 11, 7);
      final prefs = await _pumpMainShell(tester, clock: () => now);
      final popup = find.byKey(const Key('friday_kahf_popup'));
      now = now.add(const Duration(seconds: 119));
      await tester.pump(const Duration(seconds: 1));
      expect(popup, findsNothing);
      now = now.add(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(milliseconds: 450));
      expect(popup, findsOneWidget);
      expect(find.textContaining('মিশকাতুল মাসাবীহ ২১৭৫'), findsOneWidget);
      final dismiss = find.byKey(const Key('friday_kahf_dismiss'));
      await tester.ensureVisible(dismiss);
      await tester.pump();
      await tester.tap(dismiss);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));
      expect(popup, findsNothing);
      expect(prefs.getString(fridayKahfShownKey), '2026-12-11');
      await tester.pumpWidget(const SizedBox());
      await _pumpMainShell(
        tester,
        clock: () => now,
        initialPreferences: {fridayKahfShownKey: '2026-12-11'},
      );
      now = now.add(const Duration(seconds: 125));
      await tester.pump(const Duration(seconds: 1));
      await tester.pump();
      expect(popup, findsNothing);
    },
  );

  testWidgets('Friday Kahf stays off other tabs and Read opens the reader', (
    tester,
  ) async {
    var now = DateTime.utc(2026, 12, 11, 7);
    const fixture = ShortSurah(
      number: 18,
      nameBn: 'আল-কাহফ',
      nameAr: 'الكهف',
      ayahCount: 1,
      verses: [
        ShortSurahVerse(
          number: 1,
          arabic: 'الحمد لله',
          translation: 'সব প্রশংসা আল্লাহর।',
          translationNotes: '',
        ),
      ],
    );
    await _pumpMainShell(tester, clock: () => now, kahf: fixture);
    await tester.tap(
      find.descendant(
        of: find.byKey(const Key('noor-five-tab-bar')),
        matching: find.text('তাসবিহ'),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    now = now.add(const Duration(minutes: 2));
    await tester.pump(const Duration(seconds: 1));
    final popup = find.byKey(const Key('friday_kahf_popup'));
    expect(popup, findsNothing);
    await tester.tap(
      find.descendant(
        of: find.byKey(const Key('noor-five-tab-bar')),
        matching: find.text('হোম'),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(milliseconds: 450));
    expect(popup, findsOneWidget);
    final read = find.byKey(const Key('friday_kahf_read'));
    await tester.ensureVisible(read);
    await tester.pump();
    await tester.tap(read);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump();
    final reader = tester.widget<ShortSurahDetailScreen>(
      find.byType(ShortSurahDetailScreen),
    );
    expect(reader.surah.number, 18);
    expect(reader.initialAyah, 1);
  });

  testWidgets(
    'Friday Kahf does not show after two minutes on another weekday',
    (tester) async {
      var now = DateTime.utc(2026, 12, 10, 7);
      await _pumpMainShell(tester, clock: () => now);
      now = now.add(const Duration(seconds: 125));
      await tester.pump(const Duration(seconds: 1));
      expect(find.byKey(const Key('friday_kahf_popup')), findsNothing);
    },
  );

  testWidgets(
    'Home hides Fajr until Bangladesh midnight and shows only the active Tahajjud phase',
    (tester) async {
      var instant = DateTime.utc(2026, 12, 7, 14);
      await _pumpMainShell(
        tester,
        clock: () => instant,
        initialPreferences: const {'lang': 'en'},
      );
      final name = find.byKey(const Key('next_prayer_name'));
      final label = find.byKey(const Key('next_prayer_remaining_label'));
      expect(tester.widget<Text>(name).data, 'Isha');
      expect(tester.widget<Text>(label).data, 'Ends in');
      await tester.pump(const Duration(seconds: 5));
      expect(tester.widget<Text>(name).data, 'Tahajjud');
      expect(tester.widget<Text>(label).data, 'Starts in');
      instant = DateTime.utc(2026, 12, 7, 17, 59, 59);
      await tester.pump(const Duration(seconds: 5));
      expect(tester.widget<Text>(name).data, 'Tahajjud');
      expect(tester.widget<Text>(label).data, 'Starts in');
      instant = DateTime.utc(2026, 12, 7, 18);
      await tester.pump(const Duration(seconds: 1));
      expect(tester.widget<Text>(name).data, 'Fajr');
      expect(tester.widget<Text>(label).data, 'Next prayer:');
      instant = DateTime.utc(2026, 12, 7, 21);
      await tester.pump(const Duration(seconds: 4));
      expect(tester.widget<Text>(name).data, 'Tahajjud');
      expect(tester.widget<Text>(label).data, 'Ends in');
    },
  );

  testWidgets('Home switches from Duha to Dhuhr at 9 AM Bangladesh time', (
    tester,
  ) async {
    var instant = DateTime.utc(2026, 12, 7, 2, 59, 59);
    await _pumpMainShell(
      tester,
      clock: () => instant,
      initialPreferences: const {'lang': 'en'},
    );
    final prayerName = find.byKey(const Key('next_prayer_name'));

    await tester.pump(const Duration(seconds: 5));
    expect(tester.widget<Text>(prayerName).data, 'Duha');

    instant = DateTime.utc(2026, 12, 7, 3);
    await tester.pump(const Duration(seconds: 1));
    expect(tester.widget<Text>(prayerName).data, 'Dhuhr');
    expect(find.text('Duha'), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  for (final themeMode in [ThemeMode.light, ThemeMode.system, ThemeMode.dark]) {
    testWidgets(
      'Home location dropdown remains readable in ${themeMode.name} theme',
      (tester) async {
        if (themeMode == ThemeMode.system) {
          tester.binding.platformDispatcher.platformBrightnessTestValue =
              Brightness.light;
          addTearDown(
            tester.binding.platformDispatcher.clearPlatformBrightnessTestValue,
          );
        }

        await _pumpMainShell(tester, themeMode: themeMode);

        final dropdownFinder = find.byKey(const Key('home_location_dropdown'));
        expect(
          tester
              .widget<Text>(find.byKey(const Key('home_location_name')))
              .style
              ?.color,
          AppColors.primaryText,
        );
        final locationDecoration = tester.widget<Container>(
          find.byKey(const Key('home_location_chip')),
        );
        expect(
          (locationDecoration.decoration as BoxDecoration).border,
          isNotNull,
        );
        expect(
          tester.getSize(find.byKey(const Key('home_location_chip'))).width,
          lessThan(180),
        );
        final chip = tester.getRect(
          find.byKey(const Key('home_location_chip')),
        );
        final target = tester.getRect(dropdownFinder);
        expect(chip.height, 30);
        expect(target.height, greaterThanOrEqualTo(48));
        expect(target.contains(chip.topLeft), isTrue);
        for (final chipKey in ['home_sunrise_chip', 'home_sunset_chip']) {
          expect(
            tester.getSize(find.byKey(Key(chipKey))).width,
            lessThan(
              tester
                      .getSize(find.byKey(const Key('home_main_scroll_view')))
                      .width /
                  2,
            ),
          );
        }
        expect(
          find.descendant(
            of: find.byKey(const Key('home_sunrise_chip')),
            matching: find.byIcon(Icons.wb_sunny),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byKey(const Key('home_sunset_chip')),
            matching: find.byIcon(Icons.wb_twilight),
          ),
          findsOneWidget,
        );

        // The space just outside the compact outline still opens the picker.
        await tester.tapAt(Offset(target.center.dx, target.top + 2));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));

        await tester.pump(const Duration(milliseconds: 100));
        final bangladesh = find.byKey(const Key('prayer_country_BD'));
        expect(bangladesh, findsOneWidget);
        await tester.tap(bangladesh);
        await tester.pump();
        final district = find.byKey(const Key('prayer_city_dhaka'));
        final tile = tester.widget<ListTile>(district);
        expect((tile.title as Text).style?.color, const Color(0xfff2f7f4));
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets(
    'Home daily Amal tracker reads saved progress and opens its checklist',
    (tester) async {
      final today = bangladeshCalendarDate(DateTime.now());
      final dateKey =
          '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';
      await _pumpMainShell(
        tester,
        clock: DateTime.now,
        initialPreferences: {
          'daily_amal_$dateKey': ['quran', 'morning'],
        },
      );

      await tester.scrollUntilVisible(
        find.byKey(const Key('home_daily_amal_tracker_card')),
        240,
        scrollable:
            find
                .descendant(
                  of: find.byKey(const Key('home_main_scroll_view')),
                  matching: find.byType(Scrollable),
                )
                .first,
      );

      expect(find.text('দৈনিক আমল'), findsOneWidget);
      expect(find.text('২ / ৬ সম্পন্ন'), findsOneWidget);
      expect(
        tester
            .getSize(find.byKey(const Key('home_daily_amal_tracker_card')))
            .width,
        greaterThan(0),
      );

      final dailyAmal = find.byKey(const Key('home_daily_amal_tracker_card'));
      await tester.ensureVisible(dailyAmal);
      await tester.pump();
      await tester.tap(dailyAmal.hitTestable());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.text('আজকের আমলের তালিকা'), findsOneWidget);
      expect(find.text('২ / ৬'), findsOneWidget);
    },
  );

  testWidgets('Home opens the Tahajjud guide with the current pre-Fajr night', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 866);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    // 03:00 on 7 December in Bangladesh.
    final instant = DateTime.utc(2026, 12, 6, 21);
    await _pumpMainShell(tester, clock: () => instant);
    final home = find.byKey(const Key('home_main_scroll_view'));
    final shortcut = find.byKey(const Key('home_feature_tahajjud'));
    await tester.scrollUntilVisible(
      shortcut,
      180,
      scrollable:
          find.descendant(of: home, matching: find.byType(Scrollable)).first,
    );
    await tester.ensureVisible(shortcut);
    await tester.pump();
    await tester.tap(shortcut);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    final guide = tester.widget<TahajjudGuideScreen>(
      find.byType(TahajjudGuideScreen),
    );
    final today = DailyPrayerTimes.calculate(
      latitude: 23.8103,
      longitude: 90.4125,
      date: DateTime(2026, 12, 7),
      hanafi: true,
      method: PrayerCalculation.karachi,
    );
    final yesterday = DailyPrayerTimes.calculate(
      latitude: 23.8103,
      longitude: 90.4125,
      date: DateTime(2026, 12, 6),
      hanafi: true,
      method: PrayerCalculation.karachi,
    );
    String format(DateTime t) {
      final h = (t.hour % 12 == 0 ? 12 : t.hour % 12).toString().padLeft(
        2,
        '0',
      );
      final m = t.minute.toString().padLeft(2, '0');
      return '${localizeDigits('$h:$m', 'bn')} ${t.hour < 12 ? 'AM' : 'PM'}';
    }

    expect(guide.fajr, format(today.fajr));
    expect(
      guide.lastThird,
      format(DailyPrayerTimes.tahajjudStart(yesterday.maghrib, today.fajr)),
    );
    expect(guide.city, 'ঢাকা');
    expect(find.text('সহিহ বুখারি ১১৪৫'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(home, findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Friday Home card opens the exact Quran verse offline', (
    tester,
  ) async {
    await _pumpMainShell(
      tester,
      clock: () => DateTime.utc(2026, 12, 11, 7),
      dailyChapters: const [],
    );
    final entry = find.byKey(const Key('home_daily_ayah'));
    final scrollable =
        find
            .descendant(
              of: find.byKey(const Key('home_main_scroll_view')),
              matching: find.byType(Scrollable),
            )
            .first;
    await tester.scrollUntilVisible(entry, 145, scrollable: scrollable);
    final card = tester.widget<NoorDailyCard>(entry);
    expect(card.title, contains('জুমা'));
    expect(card.source, contains('৬২:৯'));
    await tester.ensureVisible(entry);
    await tester.pump();
    await tester.tap(
      find.descendant(of: entry, matching: find.text('পুরোটা দেখুন →')),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 450));
    expect(find.byKey(const Key('home_special_ayah_detail')), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('home_special_ayah_detail')),
        matching: find.textContaining('হে মুমিনরা'),
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'Arafah shows its sourced hadith independently of the daily pool',
    (tester) async {
      final date = HijriDateTime(1448, month: 12, day: 9).toGregorian();
      await _pumpMainShell(
        tester,
        clock: () => DateTime.utc(date.year, date.month, date.day, 7),
      );
      final entry = find.byKey(const Key('home_daily_hadith'));
      final scrollable =
          find
              .descendant(
                of: find.byKey(const Key('home_main_scroll_view')),
                matching: find.byType(Scrollable),
              )
              .first;
      await tester.scrollUntilVisible(entry, 145, scrollable: scrollable);
      final card = tester.widget<NoorDailyCard>(entry);
      expect(card.title, contains('আরাফা'));
      await tester.ensureVisible(entry);
      await tester.pump();
      await tester.tap(
        find.descendant(of: entry, matching: find.text('দেখুন →')),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));
      final detail = tester.widget<HadithDetailScreen>(
        find.byType(HadithDetailScreen),
      );
      expect(detail.hadith.reference, '1162b');
      expect(detail.hadith.banglaTranslation, card.text);
      expect(tester.takeException(), isNull);
    },
  );

  for (final lang in ['bn', 'en']) {
    testWidgets('Home daily ayah opens the displayed verse in $lang', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(400, 866);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await _pumpMainShell(
        tester,
        clock: () => DateTime.utc(2026, 1, 1, 12),
        initialPreferences: {'lang': lang},
        locale: Locale(lang),
        dailyChapters:
            ((jsonDecode(
                          File(
                            'assets/data/short_surahs.json',
                          ).readAsStringSync(),
                        )
                        as Map<String, dynamic>)['surahs']
                    as List<dynamic>)
                .map((x) {
                  final data = x as Map<String, dynamic>;
                  if (data['number'] == 94) {
                    final full = jsonDecode(utf8.decode(gzip.decode(
                      File('assets/data/mushaf_114.json.gz').readAsBytesSync(),
                    ))) as Map<String, dynamic>;
                    return ShortSurah.fromJson(full['94'] as Map<String, dynamic>);
                  }
                  return ShortSurah.fromJson(data);
                })
                .toList(),
      );
      final home = find.byKey(const Key('home_main_scroll_view'));
      final entry = find.byKey(const Key('home_daily_ayah'));
      final scrollable =
          find.descendant(of: home, matching: find.byType(Scrollable)).first;
      await tester.scrollUntilVisible(entry, 145, scrollable: scrollable);
      final card = tester.widget<NoorDailyCard>(entry);
      await tester.ensureVisible(entry);
      await tester.pump();
      await tester.tap(
        find.descendant(of: entry, matching: find.text(card.text)),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));
      final detail = tester.widget<ShortSurahDetailScreen>(
        find.byType(ShortSurahDetailScreen),
      );
      expect(detail.surah.number, 94);
      expect(detail.initialAyah, 6);
      expect(
        tester
            .widget<Text>(find.byKey(const Key('quran_reader_translation')))
            .data,
        card.text,
      );
      expect(
        tester.widget<Text>(find.byKey(const Key('quran_reader_arabic'))).data,
        detail.surah.verses[detail.initialAyah - 1].arabic,
      );
      expect(card.arabic, isNull);
      expect(card.previewMaxLines, 2);
      await tester.binding.handlePopRoute();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));
      expect(home, findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets(
    'Home daily hadith opens exactly the displayed hadith and Back returns Home',
    (tester) async {
      tester.view.physicalSize = const Size(400, 866);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final fixtures =
          (jsonDecode(File('assets/data/hadith.json').readAsStringSync())
                  as List<dynamic>)
              .map((raw) => Hadith.fromJson(raw as Map<String, dynamic>))
              .where((h) => h.verified && h.dailyEligible)
              .take(8)
              .toList();
      await _pumpMainShell(
        tester,
        hadiths: fixtures,
        clock: () => DateTime.utc(2026, 12, 7, 9),
      );
      final home = find.byKey(const Key('home_main_scroll_view'));
      final entry = find.byKey(const Key('home_daily_hadith'));
      await tester.scrollUntilVisible(
        entry,
        175,
        scrollable:
            find.descendant(of: home, matching: find.byType(Scrollable)).first,
      );
      final card = tester.widget<NoorDailyCard>(entry);
      final expected = fixtures.singleWhere(
        (h) =>
            card.source == '${h.source} · ${localizeDigits(h.reference, 'bn')}',
      );
      await tester.ensureVisible(entry);
      await tester.pump();
      await tester.tap(
        find.descendant(of: entry, matching: find.text('দেখুন →')),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));
      final detail = tester.widget<HadithDetailScreen>(
        find.byType(HadithDetailScreen),
      );
      expect(detail.hadith.id, expected.id);
      expect(
        find.descendant(
          of: find.byType(HadithDetailScreen),
          matching: find.text(card.text),
        ),
        findsOneWidget,
      );
      await tester.binding.handlePopRoute();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 450));
      expect(home, findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  final topFeatureDestinations = <(String, bool Function(Widget))>[
    (
      'home_feature_names',
      (w) => w is IbadahToolsScreen && w.section == IbadahToolsSection.names,
    ),
    (
      'home_feature_dua',
      (w) => w is HadithDuaScreen && w.section == HadithDuaSection.dua,
    ),
    (
      'home_feature_hadith',
      (w) => w is HadithDuaScreen && w.section == HadithDuaSection.hadith,
    ),
    ('home_feature_calendar', (w) => w is PrayerCalendarScreen),
    ('home_feature_sins', (w) => w is SinsGuideScreen),
  ];
  for (final (key, predicate) in topFeatureDestinations) {
    testWidgets('Top shortcut opens its dedicated destination: $key', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(400, 866);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await _pumpMainShell(tester);
      final home = find.byKey(const Key('home_main_scroll_view'));
      final shortcut = find.byKey(Key(key));
      // Seasonal cards change the distance to the shortcut grid.
      for (
        var step = 0;
        step < 10 && shortcut.hitTestable().evaluate().isEmpty;
        step++
      ) {
        await tester.drag(home, const Offset(0, -180));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
      }
      await tester.tap(shortcut.hitTestable());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byWidgetPredicate(predicate), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets(
    'Home dashboard displays the redesigned prayer header and features',
    (tester) async {
      await _pumpMainShell(tester);

      expect(find.byKey(const Key('home_school_picker')), findsOneWidget);
      expect(
        tester.widget<NoorNavigationBar>(find.byType(NoorNavigationBar)).labels,
        hasLength(5),
      );

      final homeScrollView = find.byKey(const Key('home_main_scroll_view'));
      expect(find.byKey(const Key('home_ramadan_calendar_card')), findsNothing);
      expect(find.byKey(const Key('home_ramadan_card')), findsNothing);
      expect(find.text('রমজানের ক্যালেন্ডার'), findsNothing);

      await tester.scrollUntilVisible(
        find.byKey(const Key('home_prayer_tracker_card')),
        240,
        scrollable:
            find
                .descendant(
                  of: homeScrollView,
                  matching: find.byType(Scrollable),
                )
                .first,
      );
      expect(find.text('আজকের ট্র্যাকার'), findsOneWidget);
      expect(find.text('নামাজ ট্র্যাকার'), findsOneWidget);
      expect(find.text('দৈনিক আমল'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('টপ ফিচার'),
        -300,
        scrollable:
            find
                .descendant(
                  of: homeScrollView,
                  matching: find.byType(Scrollable),
                )
                .first,
      );
      await tester.pump();

      expect(find.text('টপ ফিচার'), findsOneWidget);
      expect(find.text('কিবলা কম্পাস'), findsNothing);

      // Top feature items keep their three-column arrangement without tracker tiles.
      final grid = find.byKey(const Key('home_feature_grid'));
      expect(grid, findsOneWidget);
      final labels = [
        'কুরআন',
        'নামাজ',
        'আল্লাহর ৯৯ নাম',
        'হাদিস',
        'গুনাহসমূহ',
        'দোয়া',
        'তাহাজ্জুদ',
        'ক্যালেন্ডার',
        'বুকমার্ক',
      ];
      final featureGrid = tester.widget<GridView>(grid);
      expect(
        (featureGrid.childrenDelegate as SliverChildListDelegate).children,
        hasLength(labels.length),
      );
      final items = [
        for (final label in labels)
          find.descendant(of: grid, matching: find.text(label)),
      ];
      for (final item in items) {
        expect(item, findsOneWidget);
      }
      for (var row = 0; row < 3; row++) {
        final y = tester.getCenter(items[row * 3]).dy;
        expect(tester.getCenter(items[row * 3 + 1]).dy, closeTo(y, 1));
        expect(tester.getCenter(items[row * 3 + 2]).dy, closeTo(y, 1));
        expect(
          tester.getCenter(items[row * 3]).dx,
          lessThan(tester.getCenter(items[row * 3 + 1]).dx),
        );
        expect(
          tester.getCenter(items[row * 3 + 1]).dx,
          lessThan(tester.getCenter(items[row * 3 + 2]).dx),
        );
      }
    },
  );

  testWidgets(
    'Home shows three columns even in Easy Mode and keeps removed items hidden',
    (tester) async {
      tester.view.physicalSize = const Size(320, 1300);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await _pumpMainShell(
        tester,
        initialPreferences: {
          'home_easy': true,
          'home_order': ['dua', 'quran', 'prayer'],
          'home_hidden': ['hadith', 'names'],
        },
      );
      final grid = find.byKey(const Key('home_feature_grid'));
      final scrollable =
          find
              .descendant(
                of: find.byKey(const Key('home_main_scroll_view')),
                matching: find.byType(Scrollable),
              )
              .first;
      await tester.scrollUntilVisible(grid, 200, scrollable: scrollable);
      await tester.pump();
      final view = tester.widget<GridView>(grid);
      expect(
        (view.gridDelegate as SliverGridDelegateWithFixedCrossAxisCount)
            .crossAxisCount,
        3,
      );
      final children =
          (view.childrenDelegate as SliverChildListDelegate).children;
      expect(children.length, 7);
      expect(children.first.key, const Key('home_feature_dua'));
      expect(children[1].key, const Key('home_feature_quran'));
      expect(
        children.any((w) => w.key == const Key('home_feature_hadith')),
        isFalse,
      );
      expect(find.byKey(const Key('home_feature_names')), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('Removing all shortcuts leaves a path to customize Home', (
    tester,
  ) async {
    await _pumpMainShell(
      tester,
      initialPreferences: {
        'home_hidden': [
          'quran',
          'prayer',
          'names',
          'hadith',
          'sins',
          'dua',
          'tahajjud',
          'calendar',
          'bookmarks',
        ],
      },
    );
    final restore = find.byKey(const Key('home_restore_shortcuts'));
    final scrollable =
        find
            .descendant(
              of: find.byKey(const Key('home_main_scroll_view')),
              matching: find.byType(Scrollable),
            )
            .first;
    await tester.scrollUntilVisible(restore, 200, scrollable: scrollable);
    final grid = find.byKey(const Key('home_feature_grid'));
    expect(
      (tester.widget<GridView>(grid).childrenDelegate
              as SliverChildListDelegate)
          .children,
      isEmpty,
    );
    expect(restore, findsOneWidget);
  });

  testWidgets('Home keeps the mosque unobstructed and groups separated', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 3200);
    tester.view.devicePixelRatio = 1;
    tester.view.padding = const FakeViewPadding(top: 26);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPadding);
    await _pumpMainShell(
      tester,
      clock: () => DateTime.utc(2026, 12, 30, 6),
      dailyChapters:
          ((jsonDecode(File('assets/data/short_surahs.json').readAsStringSync())
                      as Map<String, dynamic>)['surahs']
                  as List<dynamic>)
              .map((x) => ShortSurah.fromJson(x as Map<String, dynamic>))
              .toList(),
      hadiths: [
        Hadith.fromJson(
          (jsonDecode(File('assets/data/hadith.json').readAsStringSync())
                      as List)
                  .first
              as Map<String, dynamic>,
        ),
      ],
    );

    expect(find.byKey(const Key('countdown_calendar')), findsOneWidget);
    Rect bounds(String key) => tester.getRect(find.byKey(Key(key)));
    final header = bounds('home_header_panel');
    final location = bounds('home_location_chip');
    expect(location.top, greaterThan(header.bottom));

    final title = tester.getRect(find.text('টপ ফিচার'));
    final tile = bounds('home_feature_quran');
    expect(tile.top - title.bottom, inInclusiveRange(0, 5));
    final topFeatures = bounds('home_top_features_panel');
    final ayah = bounds('home_daily_ayah');
    final hadith = bounds('home_daily_hadith');
    final tracker = bounds('home_trackers_dashboard');
    expect(ayah.top - topFeatures.bottom, greaterThanOrEqualTo(12));
    expect(hadith.top - ayah.bottom, greaterThanOrEqualTo(12));
    final prayer = bounds('home_prayer_guide_dashboard');
    final wudu = bounds('home_wudu_guide_dashboard');
    expect(prayer.top - hadith.bottom, greaterThanOrEqualTo(12));
    expect(wudu.top - prayer.bottom, greaterThanOrEqualTo(10));
    expect(tracker.top - wudu.bottom, greaterThanOrEqualTo(12));
    final dashboard = find.byKey(const Key('home_trackers_dashboard'));
    for (final key in [
      'home_prayer_tracker_card',
      'home_daily_amal_tracker_card',
    ]) {
      expect(
        find.descendant(of: dashboard, matching: find.byKey(Key(key))),
        findsOneWidget,
      );
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets('Home shows all three full dates for the Bangladesh calendar day', (
    tester,
  ) async {
    // 18:30 UTC is already 00:30 on the following day in Bangladesh.
    final instant = DateTime.utc(2026, 11, 21, 18, 30);
    await _pumpMainShell(tester, clock: () => instant);

    expect(
      tester.widget<Text>(find.byKey(const Key('home_gregorian_date'))).data,
      '২২ নভেম্বর ২০২৬',
    );
    expect(
      tester.widget<Text>(find.byKey(const Key('home_weekday'))).data,
      'রবিবার',
    );

    final date = DateTime(2026, 11, 22);
    final bangla = BanglaDate.fromDateTime(date);
    expect(
      tester.widget<Text>(find.byKey(const Key('home_bangla_date'))).data,
      '${localizeDigits(bangla.dayInt, 'bn')} ${bangla.monthName} ${localizeDigits(bangla.yearInt, 'bn')}',
    );

    expect(
      find.text('স্থানীয় চাঁদ দেখার ওপর হিজরি তারিখ নির্ভর করে।'),
      findsOneWidget,
    );
    final hijri = HijriDateTime.fromGregorian(date);
    const hijriMonthsAr = [
      'مُحَرَّم',
      'صَفَر',
      'رَبِيعُ الأَوَّل',
      'رَبِيعُ الآخِر',
      'جُمَادَى الأُولَى',
      'جُمَادَى الآخِرَة',
      'رَجَب',
      'شَعْبَان',
      'رَمَضَان',
      'شَوَّال',
      'ذُو القَعْدَة',
      'ذُو الحِجَّة',
    ];
    const hijriMonthsBn = [
      'মহররম',
      'সফর',
      'রবিউল আউয়াল',
      'রবিউস সানি',
      'জমাদিউল আউয়াল',
      'জমাদিউস সানি',
      'রজব',
      'শাবান',
      'রমজান',
      'শাওয়াল',
      'জিলকদ',
      'জিলহজ',
    ];
    expect(
      tester.widget<Text>(find.byKey(const Key('home_hijri_date'))).data,
      '${localizeDigits(hijri.day, 'bn')} ${hijriMonthsBn[hijri.month - 1]} ${localizeDigits(hijri.year, 'bn')} হিজরি',
    );
    ProviderScope.containerOf(
      tester.element(find.byType(MainShell)),
    ).read(settingsProvider.notifier).setLang('en');
    await tester.pump();
    expect(
      tester.widget<Text>(find.byKey(const Key('home_hijri_date'))).data,
      '${hijri.day} ${hijriMonthsAr[hijri.month - 1]} ${hijri.year} هـ',
    );
    expect(
      tester.widget<Text>(find.byKey(const Key('home_gregorian_date'))).data,
      '22 November 2026',
    );
    expect(
      find.text('Hijri dates depend on local moon sighting.'),
      findsOneWidget,
    );
    expect(
      tester.widget<Text>(find.byKey(const Key('home_bangla_date'))).data,
      '${bangla.dayInt} ${['Boishakh', 'Joishtho', 'Asharh', 'Shrabon', 'Bhadro', 'Ashwin', 'Kartik', 'Ogrohayon', 'Poush', 'Magh', 'Falgun', 'Choitro'][bangla.monthInt - 1]} ${bangla.yearInt}',
    );
  });

  testWidgets(
    'Home keeps all three full date labels visible on narrow screens',
    (tester) async {
      tester.view.physicalSize = const Size(320, 740);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final instant = DateTime.utc(2026, 11, 21, 18, 30);
      await _pumpMainShell(tester, clock: () => instant);

      for (final key in [
        'home_hijri_date',
        'home_gregorian_date',
        'home_bangla_date',
      ]) {
        final dateText = tester.widget<Text>(find.byKey(Key(key)));
        expect(
          dateText.maxLines,
          isNull,
          reason: '$key must not truncate the date',
        );
        expect(
          dateText.overflow,
          isNull,
          reason: '$key must wrap instead of using ellipsis',
        );
        expect(dateText.data, isNotEmpty);
      }
      final row = find.byKey(const Key('home_hijri_location_row'));
      final note = find.byKey(const Key('home_hijri_moon_sighting'));
      final location = find.byKey(const Key('home_location_dropdown'));
      expect(tester.getSize(row).height, 48);
      expect(
        tester.getTopRight(note).dx,
        lessThan(tester.getTopLeft(location).dx),
      );
      expect(
        find.text('স্থানীয় চাঁদ দেখার ওপর হিজরি তারিখ নির্ভর করে।'),
        findsOneWidget,
      );

      final layoutException = tester.takeException();
      if (layoutException != null) {
        debugPrint(layoutException.toString());
        debugDumpRenderTree();
      }
      expect(layoutException, isNull);
    },
  );

  testWidgets('Home reads prayer and amal entries from earlier installs', (
    tester,
  ) async {
    const dateKey = '2026-11-22';
    const oldPrayer = ['fajr', 'asr'];
    const oldAmal = ['quran'];
    final prefs = await _pumpMainShell(
      tester,
      clock: () => DateTime.utc(2026, 11, 22, 9),
      initialPreferences: {
        'prayer_tracker_$dateKey': oldPrayer,
        'daily_amal_$dateKey': oldAmal,
      },
    );
    final scroll =
        find
            .descendant(
              of: find.byKey(const Key('home_main_scroll_view')),
              matching: find.byType(Scrollable),
            )
            .first;
    final prayer = find.byKey(const Key('home_prayer_tracker_card'));
    final amal = find.byKey(const Key('home_daily_amal_tracker_card'));
    await tester.scrollUntilVisible(prayer, 180, scrollable: scroll);
    expect(
      find.descendant(of: prayer, matching: find.text('২ / ৫ সম্পন্ন')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: amal, matching: find.text('১ / ৬ সম্পন্ন')),
      findsOneWidget,
    );
    expect(prefs.getStringList('prayer_tracker_$dateKey'), oldPrayer);
    expect(prefs.getStringList('daily_amal_$dateKey'), oldAmal);
  });

  testWidgets('Home calendar icon opens the separate prayer calendar screen', (
    tester,
  ) async {
    await _pumpMainShell(tester);

    await tester.tap(find.byKey(const Key('home_open_prayer_calendar')));
    final calendarScroll = find.byKey(const Key('prayer_calendar_scroll_view'));
    // The district asset is read asynchronously when this route first opens.
    for (var i = 0; i < 35 && calendarScroll.evaluate().isEmpty; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }

    expect(find.byType(PrayerCalendarScreen), findsOneWidget);
    expect(calendarScroll, findsOneWidget);

    for (final section in [
      'সালাতের সময়',
      'নফল সালাতের সময়',
      'সালাতের নিষিদ্ধ সময়',
      'সাওমের সময়সূচী',
      'সূর্যোদয় ও সূর্যাস্ত',
    ]) {
      await tester.scrollUntilVisible(
        find.text(section),
        260,
        scrollable: find.descendant(
          of: calendarScroll,
          matching: find.byType(Scrollable),
        ),
      );
      expect(find.text(section), findsOneWidget);
    }

    await tester.tap(find.byType(BackButton));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.byKey(const Key('home_school_picker')), findsOneWidget);
  });

  testWidgets('Only secondary slides show the next prayer inside the hero', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await _pumpMainShell(
      tester,
      clock: () => DateTime.utc(2026, 12, 6, 11, 40),
      initialPreferences: const {'lang': 'en', 'font_scale': 1.4},
    );
    final card = find.byKey(const Key('next_prayer_arc'));
    final pinned = find.byKey(const Key('home_pinned_next'));
    final next = find.byKey(const Key('home_upcoming_prayer_time'));
    expect(pinned, findsNothing);
    final bounds = tester.getRect(card);
    await tester.pump(const Duration(seconds: 5));
    await tester.pump(const Duration(milliseconds: 500));
    expect(
      tester.widget<Text>(find.byKey(const Key('next_prayer_name'))).data,
      'Maghrib',
    );
    expect(find.descendant(of: card, matching: pinned), findsOneWidget);
    expect(tester.widget<Text>(next).data, startsWith('Isha'));
    expect(tester.getRect(card), bounds);
    expect(
      tester.getRect(next).right,
      lessThan(bounds.left + bounds.width * .54),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('After Isha the fixed schedule names tomorrow’s Fajr', (
    tester,
  ) async {
    await _pumpMainShell(
      tester,
      clock: () => DateTime.utc(2026, 12, 6, 14),
      initialPreferences: const {'lang': 'en'},
    );
    final fixed = find.byKey(const Key('home_pinned_next'));
    expect(
      find.descendant(of: fixed, matching: find.textContaining('Tomorrow')),
      findsOneWidget,
    );
    expect(
      tester
          .widget<Text>(find.byKey(const Key('home_upcoming_prayer_time')))
          .data,
      startsWith('Fajr'),
    );
  });

  testWidgets(
    'Isha start and Maghrib end have different skies at the same instant',
    (tester) async {
      await _pumpMainShell(
        tester,
        clock: () => DateTime.utc(2026, 12, 6, 11, 40),
      );
      expect(find.byKey(const ValueKey('prayer_scene_night')), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byKey(const ValueKey('prayer_scene_dusk')), findsOneWidget);
      expect(find.byKey(const ValueKey('prayer_scene_night')), findsNothing);
    },
  );

  final prayerScenes = <(String, DateTime)>[
    ('prayer_scene_dawn', DateTime.utc(2026, 12, 6, 23, 40)),
    ('prayer_scene_day', DateTime.utc(2026, 12, 6, 4, 15)),
    ('prayer_scene_afternoon', DateTime.utc(2026, 12, 6, 7)),
    ('prayer_scene_dusk', DateTime.utc(2026, 12, 6, 10)),
    ('prayer_scene_night', DateTime.utc(2026, 12, 6, 14)),
  ];
  for (final (asset, now) in prayerScenes) {
    testWidgets('Prayer hero selects its countdown scene: $asset', (
      tester,
    ) async {
      await _pumpMainShell(tester, clock: () => now);
      final hero = find.byKey(const Key('next_prayer_arc'));
      expect(
        find.descendant(of: hero, matching: find.byKey(ValueKey(asset))),
        findsOneWidget,
      );
      final photo = tester.widget<Image>(
        find.byKey(const Key('prayer_scene_mosque')),
      );
      expect(photo.fit, BoxFit.contain);
      expect(
        (photo.image as AssetImage).assetName,
        'assets/images/noori_lake_sunset.webp',
      );
      expect(find.byKey(const Key('next_prayer_countdown')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets(
    'The prayer hero contains its title, live countdown and compact schedule',
    (tester) async {
      await _pumpMainShell(tester);
      final hero = find.byKey(const Key('next_prayer_arc'));
      final bounds = tester.getRect(hero);
      for (final key in [
        'next_prayer_name',
        'next_prayer_remaining_label',
        'next_prayer_countdown',
      ]) {
        final part = tester.getRect(find.byKey(Key(key)));
        expect(part.top, greaterThanOrEqualTo(bounds.top));
        expect(part.bottom, lessThanOrEqualTo(bounds.bottom));
      }
      expect(
        tester.getSize(find.byKey(const Key('home_prayer_times_card'))).height,
        lessThan(130),
      );
    },
  );

  testWidgets(
    'Home prayer countdown slides to the second item every five seconds',
    (tester) async {
      await _pumpMainShell(tester, clock: () => DateTime.utc(2026, 12, 6, 7));

      final countdownName = find.byKey(const Key('next_prayer_name'));
      final firstName = tester.widget<Text>(countdownName).data;
      final paginator = find.byKey(const Key('home_prayer_pagination'));
      expect(
        tester.widget<Semantics>(paginator).properties.label,
        contains('১'),
      );
      expect(find.byKey(const ValueKey('home_prayer_page_1')), findsOneWidget);
      expect(find.byKey(const ValueKey('home_prayer_page_2')), findsNothing);

      await tester.pump(const Duration(seconds: 5));
      await tester.pump(const Duration(milliseconds: 500));

      expect(countdownName, findsOneWidget);
      final secondName = tester.widget<Text>(countdownName).data;
      expect(secondName, isNot(firstName));
      expect(
        tester.widget<Semantics>(paginator).properties.label,
        endsWith('২'),
      );
    },
  );

  testWidgets('Five bottom tabs open their matching sections', (tester) async {
    await _pumpMainShell(tester);

    await tester.tap(find.byKey(const Key('noor-nav-4')));
    await tester.pump();
    expect(find.byKey(const Key('more_scroll')), findsOneWidget);

    final bar = find.byType(NoorNavigationBar);
    final destinations = tester.widget<NoorNavigationBar>(bar).labels;
    expect(destinations, ['হোম', 'কুরআন', 'হাদিস ও দোয়া', 'তাসবিহ', 'আরও']);
    await tester.tap(
      find.descendant(of: bar, matching: find.text(destinations[1])),
    );
    await tester.pump();
    expect(find.byType(ShortSurahsScreen), findsOneWidget);

    await tester.tap(
      find.descendant(of: bar, matching: find.text(destinations[2])),
    );
    await tester.pump();
    expect(
      tester.widget<HadithDuaScreen>(find.byType(HadithDuaScreen)).section,
      HadithDuaSection.all,
    );

    await tester.tap(
      find.descendant(of: bar, matching: find.text(destinations[3])),
    );
    await tester.pump();
    expect(find.byType(TasbihScreen), findsOneWidget);

    await tester.tap(find.byKey(const Key('noor-nav-4')));
    await tester.pump();
    await tester.scrollUntilVisible(
      find.byKey(const Key('more_utility_dashboard')),
      100,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.byKey(const Key('more_utility_dashboard')), findsOneWidget);

    await tester.tap(find.text('হোম'));
    await tester.pump();
    expect(find.byKey(const Key('home_school_picker')), findsOneWidget);
  });

  testWidgets('Home bell opens the More notification controls', (tester) async {
    await _pumpMainShell(tester);
    await tester.tap(find.byKey(const Key('home_notification_settings')));
    await tester.pump();
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    final tabs = tester.widget<NoorNavigationBar>(
      find.byType(NoorNavigationBar, skipOffstage: false),
    );
    expect(tabs.selectedIndex, 4);
    expect(
      find.byKey(const Key('prayer_notifications_switch')).hitTestable(),
      findsOneWidget,
    );
  });

  testWidgets('rapid prayer taps toggle from the latest optimistic state', (
    tester,
  ) async {
    final prefs = await _pumpMainShell(tester);

    final now = bangladeshWallClock(DateTime.now());
    final dateKey =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

    final fajrButton = find.byKey(const Key('home_prayer_toggle_fajr'));
    expect(fajrButton, findsOneWidget);
    await tester.tap(fajrButton);
    await tester.pump();
    await tester.tap(fajrButton);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 20));

    expect(
      prefs.getStringList('prayer_tracker_$dateKey') ?? [],
      isNot(contains('fajr')),
    );
  });

  testWidgets('Prayer status circle updates the daily saved tracker', (
    tester,
  ) async {
    final prefs = await _pumpMainShell(tester);

    final now = bangladeshWallClock(DateTime.now());
    final dateKey =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

    await tester.tap(find.byKey(const Key('home_prayer_toggle_fajr')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 10));

    expect(prefs.getStringList('prayer_tracker_$dateKey'), contains('fajr'));

    await tester.tap(find.byKey(const Key('home_prayer_toggle_fajr')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 10));

    expect(
      prefs.getStringList('prayer_tracker_$dateKey'),
      isNot(contains('fajr')),
    );
  });
}
