import 'package:flutter_local_notifications/flutter_local_notifications.dart' show AndroidFlutterLocalNotificationsPlugin;
import 'dart:convert';
import 'package:islamic_app/features/settings/screens/prayer_tools.dart';
import 'package:islamic_app/features/home/models/home_city.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:islamic_app/core/services/companion_schedule.dart';
import 'package:islamic_app/core/services/first_run_language.dart';
import 'package:islamic_app/core/services/friday_reminders.dart';
import 'package:islamic_app/core/services/prefs.dart';
import 'package:islamic_app/core/localization/app_strings.dart';
import 'package:islamic_app/core/localization/noori_labels.dart';
import 'package:islamic_app/core/time/prayer_clock.dart';
import 'package:islamic_app/features/quran/screens/short_surahs_screen.dart';
import 'package:islamic_app/features/home/screens/home_preferences.dart';
import 'package:islamic_app/features/settings/screens/personal_reminders.dart';
import 'package:islamic_app/features/settings/services/quran_activity_tracker.dart';
import 'package:islamic_app/shared/widgets/content_actions.dart';
import 'package:islamic_app/shared/widgets/noori_text.dart';

void main() {
  AndroidFlutterLocalNotificationsPlugin.registerWith();
  TestWidgetsFlutterBinding.ensureInitialized();
  Future<SharedPreferences> preferences([
    Map<String, Object> data = const {},
  ]) async {
    SharedPreferences.setMockInitialValues(data);
    return SharedPreferences.getInstance();
  }

  test(
    'Verse references accept four number systems and reject invalid addresses',
    () {
      expect(parseAyahSearch(' ২:২৫৫ '), (2, 255));
      expect(parseAyahSearch('18:10'), (18, 10));
      expect(parseAyahSearch('٩٤:٥'), (94, 5));
      expect(parseAyahSearch('۱۱۲:۴'), (112, 4));
      expect(parseAyahSearch('१:७'), (1, 7));
      for (final q in ['1:8', '115:1', '3:0', '1:1:2', '1:']) {
        expect(parseAyahSearch(q), isNull);
      }
      expect(normalizeAyahQuery('رِزْقٌ'), 'رزق');
    },
  );
  test('Offline text results map to the original unchanged Quran', () async {
    for (final query in ['ধৈর্য', 'رِزْقٌ', 'forgiveness']) {
      final hits = await findAyahs(query);
      expect(hits, isNotEmpty, reason: query);
      final (chapter, number, text) = hits.first;
      final v = (await loadSurahByNumber(chapter)).verses[number - 1];
      expect([v.arabic, v.translation, v.translationEn], contains(text));
    }
    expect(await findAyahs('۲:۲۵۵'), hasLength(1));
    expect(await findAyahs('112:5'), isEmpty);
  }, timeout: const Timeout(Duration(minutes: 2)));
  test('Hindi and Urdu publisher editions cover each of 6236 ayahs', () async {
    for (final lang in ['hi', 'ur']) {
      final extra = await loadExtraMeanings(
        lang,
        List.generate(114, (i) => i + 1),
      );
      expect(extra.length, 114);
      final all = extra.values.expand((v) => v).toList();
      expect(all.length, 6236);
      expect(all.every((v) => v.$1.trim().isNotEmpty), isTrue);
      expect(all.any((v) => v.$2.isNotEmpty), isTrue);
      expect(translationCredit(lang), contains('QuranEnc.com'));
    }
  }, timeout: const Timeout(Duration(minutes: 2)));
  test(
    'Topical references are valid and original Arabic is available',
    () async {
      expect(readingTopics, hasLength(14));
      final allReferences = <String>{};
      for (final row in readingTopics) {
        for (final key in [...row.$5, ...row.$6]) {
          final (s, a) = parseAyahSearch(key)!;
          final verse = (await loadSurahByNumber(s)).verses[a - 1];
          expect(verse.number, a);
          expect(verse.arabic.trim(), isNotEmpty);
          expect(verse.translation.trim(), isNotEmpty);
          allReferences.add(key);
        }
      }
      expect(allReferences, hasLength(44));
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );
  test(
    'Khatam follows confirmed complete pages, adjusts to missed days and preserves history',
    () async {
      final p = await preferences({
        'quran_activity_ayahs': ['1:1', '1:2'],
      });
      final day = DateTime.utc(2026, 12, 21);
      for (final duration in [30, 60, 90, 180, 77]) {
        await startKhatam(p, duration, day);
        final empty = await KhatamProgress.from(p, day);
        expect(empty.goal, (604 / duration).ceil());
        expect(empty.completed, 0);
        expect(empty.daysLeft, duration);
      }
      await startKhatam(p, 30, day);
      final tracker = QuranActivityTracker.instance;
      await tracker.recordListening(1, 1, now: day);
      expect(p.getStringList('quran_heard_2026-12-21'), ['1:1']);
      expect((await KhatamProgress.from(p, day)).next, (1, 1));
      for (final i in [1, 2, 3, 4, 5, 6, 6]) {
        await tracker.recordAyah(1, i, now: day);
      }
      final partial = await KhatamProgress.from(p, day);
      expect(partial.completed, 0);
      expect(partial.next, (1, 7));
      await tracker.recordAyah(1, 7, now: day);
      final first = await KhatamProgress.from(p, day);
      expect(first.completed, 1);
      expect(first.today, 1);
      expect(first.goal, 21);
      final after = await KhatamProgress.from(
        p,
        day.add(const Duration(days: 10)),
      );
      expect(after.completed, 1);
      expect(after.today, 0);
      expect(after.goal, 31);
      await startKhatam(p, 60, day);
      expect((await KhatamProgress.from(p, day)).completed, 0);
      expect(p.getStringList('quran_activity_ayahs'), hasLength(7));
    },
  );
  test(
    'Office, home and Friday timetable are separate, leads migrate correctly',
    () async {
      final p = await preferences({
        'jamaat_dhaka_maghrib': 1045,
        'jamaat_walk_dhaka': 7,
        'jamaat_alert_dhaka': true,
        'jamaat_dhaka_dhuhr': 800,
        'jamaat_friday_dhaka': ['780', '840'],
        'jamaat_office_dhaka_maghrib': 1080,
        'alert_lead': 5,
        'alert_lead_fajr': 15,
        'alert_lead_maghrib': 0,
      });
      expect(prayerLead(p, 'fajr'), 15);
      expect(prayerLead(p, 'isha'), 5);
      expect(prayerLead(p, 'maghrib'), 0);
      final friday = DateTime.utc(2026, 12, 25);
      final times = MosqueTimes.load(p, 'dhaka');
      expect(times.events(friday), [
        (780, 'friday'),
        (840, 'friday'),
        (1045, 'maghrib'),
      ]);
      final notice =
          planExtras(
            p,
            'dhaka',
            prayerZone('Asia/Dhaka'),
            friday,
            days: 0,
          ).last;
      expect((notice.time.hour, notice.time.minute), (17, 18));
      expect(notice.text, contains('৭ মিনিট'));
      await p.setBool('jamaat_office_dhaka', true);
      expect(MosqueTimes.load(p, 'dhaka').daily[3], 1080);
      expect(planExtras(p, 'dhaka', prayerZone('Asia/Dhaka'), friday), isEmpty);
    },
  );
  test(
    'QR rejects malformed, expired, wrong city and out of range, round trips only times',
    () {
      final now = DateTime.utc(2026, 12, 21);
      const m = MosqueTimes('dhaka', [300, null, null, 1045, null], [780, 840]);
      final code = m.encode(now);
      expect(MosqueTimes.decode(code, 'dhaka', now).friday, [780, 840]);
      expect(
        () => MosqueTimes.decode(code, 'mumbai', now),
        throwsFormatException,
      );
      expect(
        () =>
            MosqueTimes.decode(code, 'dhaka', now.add(const Duration(days: 8))),
        throwsFormatException,
      );
      for (final invalid in [
        'abc',
        'NOORI1.@@',
        'NOORI1.${base64Url.encode(utf8.encode(jsonEncode([
          "dhaka",
          now.millisecondsSinceEpoch,
          [1440, null, null, null, null],
          [],
        ])))}',
      ]) {
        expect(
          () => MosqueTimes.decode(invalid, 'dhaka', now),
          throwsFormatException,
        );
      }
    },
  );
  test(
    'DST gaps skipped and previous-day mosque departures use real instants',
    () async {
      expect(
        mosqueInstant(
          prayerZone('America/New_York'),
          DateTime.utc(2026, 3, 8),
          150,
        ),
        isNull,
      );
      final p = await preferences({
        'jamaat_alert_dhaka': true,
        'jamaat_dhaka_fajr': 5,
        'jamaat_walk_dhaka': 10,
      });
      final next =
          planExtras(
            p,
            'dhaka',
            prayerZone('Asia/Dhaka'),
            DateTime.utc(2026, 12, 21, 17, 30),
            days: 1,
          ).first.time;
      expect((next.day, next.hour, next.minute), (21, 23, 55));
    },
  );
  test('A calendar-only setup still renews across a 30-day gap', () async {
    final p = await preferences({'alert_calendar': true});
    final zone = prayerZone('Asia/Dhaka');
    final quiet = List.generate(
      12,
      (n) => DateTime.utc(2026, n + 1, 1),
    ).firstWhere((date) => planExtras(p, 'dhaka', zone, date).isEmpty);
    expect(planExtras(p, 'dhaka', zone, quiet, days: 360), isNotEmpty);
    expect(renewCompanionSchedule(p, 'dhaka'), isTrue);
    await p.setBool('alert_calendar', false);
    expect(renewCompanionSchedule(p, 'dhaka'), isFalse);
    await p.setBool('alert_fasts', true);
    expect(renewCompanionSchedule(p, 'dhaka'), isTrue);
    expect(numericInput('০৭ ٠٧ ۰۷ ०७'), '07 07 07 07');
    expect(
      leaveText('bn', 'মাগরিব', 7),
      contains('মাগরিবের জামাত ৭ মিনিট পরে'),
    );
    expect(leaveText('bn', 'এশা', 7), contains('এশার জামাত ৭ মিনিট পরে'));
    expect(leaveText('bn', 'জুমা', 7), contains('জুমার জামাত ৭ মিনিট পরে'));
  });
  testWidgets('Independent lead values survive large type on narrow screens', (
    tester,
  ) async {
    final p = await preferences({
      'lang': 'bn',
      'alert_lead_maghrib': 20,
      'notifications_prayer_enabled': true,
    });
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(
            size: Size(320, 640),
            textScaler: TextScaler.linear(1.8),
          ),
          child: Scaffold(
            body: SingleChildScrollView(child: PrayerTools(p, true)),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(seconds: 1));
    final tile = find.byType(ExpansionTile);
    await tester.ensureVisible(tile);
    await tester.tap(tile);
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(DropdownButton<int>), findsNWidgets(5));
    final choice = find.byKey(const ValueKey('alert_lead_maghrib'));
    await tester.ensureVisible(choice);
    expect(tester.widget<DropdownButton<int>>(choice).value, 20);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
  test('Never suggest optional fast on Ramadan, Eid or days of Tashriq', () {
    int days = 0, fasts = 0;
    for (var i = 0; i < 730; i++) {
      final row = islamicEvent(DateTime.utc(2026, 1, 1 + i), 0, 'bn');
      if (row.title != null) days++;
      if (row.fast) {
        fasts++;
        expect([1, 4], contains(row.date.weekday));
        expect(
          row.month == 9 ||
              row.month == 10 && row.day == 1 ||
              row.month == 12 && row.day >= 10 && row.day <= 13,
          isFalse,
        );
      }
    }
    expect(days, greaterThanOrEqualTo(12));
    expect(fasts, greaterThan(130));
  });
  test(
    'Private dua supports editing without placing text on lock screen',
    () async {
      final p = await preferences();
      const prayer = PersonalPrayer('1', 'private text', 420);
      await p.setStringList(PersonalPrayer.key, [prayer.encode()]);
      expect(PersonalPrayer.read(p).single.minute, 420);
      expect(PersonalPrayer.read(p).single.body, prayer.body);
      expect(
        inLang('bn', 'দোয়া', 'Dua', '', '', ''),
        isNot(contains(prayer.body)),
      );
    },
  );
  test(
    'Home order deduplicates unknown keys, practice covers the entire selected range',
    () {
      final keys = homeOrder(['dua', 'bad', 'dua', 'quran']);
      expect(keys.length, featureKeys.length);
      expect(keys.first, 'dua');
      for (final count in [3, 5, 10]) {
        final range = practiceOrder(4, 6, count).toList();
        expect(range, hasLength(count * 3));
        expect(range.last, 6);
        expect(practiceOrder(2, 2, count), everyElement(2));
      }
      expect(() => practiceOrder(2, 1, 5).toList(), throwsFormatException);
    },
  );
  for (final lang in appLanguages.keys) {
    test('$lang prayer labels, reminders and text direction', () async {
      final p = await preferences({
        'lang': lang,
        'jamaat_alert_dhaka': true,
        'jamaat_dhaka_fajr': 330,
        'alert_calendar': true,
        'alert_fasts': true,
      });
      for (final n in prayersN) {
        expect(AppStrings(lang).t(n), isNot(n));
      }
      expect(
        writingDirection(lang),
        lang == 'ar' || lang == 'ur' ? TextDirection.rtl : TextDirection.ltr,
      );
      expect(uiLabel(lang, 'Next reminder'), isNotEmpty);
      final list = planExtras(
        p,
        'dhaka',
        prayerZone('Asia/Dhaka'),
        DateTime.utc(2026, 12, 21),
      );
      expect(list, isNotEmpty);
      expect(
        list.every((e) => e.text.isNotEmpty && e.title.isNotEmpty),
        isTrue,
      );
      if (!['en', 'bn'].contains(lang)) {
        expect(adhkarCopy(lang, true), isNotNull);
        expect(fridayCopy(FridayReminder.fridayDarud, lang), isNotNull);
        expect(list.first.text, isNot(contains('Time to leave')));
      }
    });
  }
  testWidgets('Custom order, hidden items and larger home mode persist', (
    tester,
  ) async {
    final p = await preferences();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPrefsProvider.overrideWithValue(p)],
        child: const MaterialApp(home: HomePreferences()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Move down').first);
    await tester.pumpAndSettle();
    expect(p.getStringList('home_order')!.first, 'prayer');
    await tester.tap(find.byKey(const ValueKey('remove_prayer')));
    await tester.pumpAndSettle();
    expect(p.getStringList('home_hidden'), ['prayer']);
    expect(find.byKey(const ValueKey('custom_prayer')), findsNothing);
    final restore = find.byKey(const ValueKey('restore_prayer'));
    await tester.scrollUntilVisible(restore, 250);
    await tester.tap(restore);
    await tester.pumpAndSettle();
    expect(p.getStringList('home_hidden'), isEmpty);
    expect(p.getStringList('home_order')!.last, 'prayer');
    await tester.scrollUntilVisible(find.byKey(const Key('easy_mode')), -300);
    await tester.tap(find.byKey(const Key('easy_mode')));
    await tester.pumpAndSettle();
    expect(p.getBool('home_easy'), isTrue);
  });
  testWidgets('All removed shortcuts stay removed and can be restored', (
    tester,
  ) async {
    final p = await preferences({'home_hidden': featureKeys});
    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPrefsProvider.overrideWithValue(p)],
        child: const MaterialApp(home: HomePreferences()),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('custom_quran')), findsNothing);
    final restore = find.byKey(const ValueKey('restore_quran'));
    await tester.tap(restore);
    await tester.pumpAndSettle();
    expect(p.getStringList('home_hidden')!.length, 8);
    expect(p.getStringList('home_order')!.last, 'quran');
    final reset = find.byKey(const Key('restore_all_home'));
    await tester.scrollUntilVisible(reset, 300);
    await tester.tap(reset);
    await tester.pumpAndSettle();
    expect(p.getStringList('home_hidden'), isEmpty);
    expect(p.getStringList('home_order'), featureKeys);
    expect(tester.takeException(), isNull);
  });
  testWidgets(
    'Mosque, calendar, plan and personal dua work on narrow screens',
    (tester) async {
      await preferences();
      await tester.runAsync(loadPrayerCountries);
      tester.view.physicalSize = const Size(320, 710);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      for (final view in const <Widget>[
        MyMosques(),
        IslamicDays(),
        KhatamScreen(),
        PersonalDuas(),
        QuranTopics(),
      ]) {
        await tester.pumpWidget(
          MaterialApp(
            home: MediaQuery(
              data: const MediaQueryData(
                size: Size(320, 710),
                textScaler: TextScaler.linear(1.6),
              ),
              child: view,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
      }
    },
  );
  testWidgets(
    'Reader tools stay inside a 320-pixel wide layout at large type',
    (tester) async {
      await preferences();
      tester.view.physicalSize = const Size(320, 750);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        const MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(
              size: Size(320, 750),
              textScaler: TextScaler.linear(1.5),
            ),
            child: ShortSurahsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      for (final label in [
        'Find an ayah',
        'Khatam planner',
        'By topic',
        'Audio storage',
      ]) {
        final target = find.text(label, findRichText: true);
        expect(target, findsOneWidget);
        final r = tester.getRect(target);
        expect(r.left, greaterThanOrEqualTo(0), reason: label);
        expect(r.right, lessThanOrEqualTo(320), reason: label);
      }
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('Public topic index opens the original referenced verse', (
    tester,
  ) async {
    await preferences();
    await tester.runAsync(() => loadSurahByNumber(13));
    await tester.pumpWidget(const MaterialApp(home: ShortSurahsScreen()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('By topic'));
    await tester.pumpAndSettle();
    expect(find.byType(QuranTopics), findsOneWidget);
    expect(
      find.textContaining('Topic selection awaits scholarly review'),
      findsOneWidget,
    );
    final topic = find.byKey(const ValueKey('quran_topic_Worry and peace'));
    await tester.tap(topic);
    await tester.pumpAndSettle();
    final verse = find.byKey(const ValueKey('topic_Worry and peace_13:28'));
    await tester.ensureVisible(verse);
    await tester.tap(verse);
    await tester.pumpAndSettle();
    final reader = tester.widget<ShortSurahDetailScreen>(
      find.byType(ShortSurahDetailScreen),
    );
    expect(reader.surah.number, 13);
    expect(reader.initialAyah, 28);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Source card produces PNG for Arabic and long translation', (
    tester,
  ) async {
    final png = await tester.runAsync(
      () => renderSourceCard('Dua', 'رَبَّنَا', 'আল্লাহ ' * 300, '2:201'),
    );
    expect(png!.take(4), [137, 80, 78, 71]);
  });
}
