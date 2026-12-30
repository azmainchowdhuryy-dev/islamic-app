import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:islamic_app/core/localization/app_strings.dart';
import 'package:islamic_app/core/services/ramadan_schedule.dart';
import 'package:islamic_app/core/services/companion_schedule.dart';
import 'package:islamic_app/features/home/models/home_city.dart';
import 'package:islamic_app/features/ramadan/screens/ramadan_journal.dart';
import 'package:islamic_app/features/ramadan/screens/ramadan_export.dart';
import 'package:islamic_app/features/ramadan/screens/zakat_assets.dart';
import 'package:islamic_app/features/ramadan/widgets/ramadan_dashboard_widgets.dart';
import 'package:islamic_app/features/settings/services/quran_activity_tracker.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const city = HomeCity(
    id: 'dhaka',
    nameBn: 'ঢাকা',
    nameEn: 'Dhaka',
    lat: 23.8103,
    lng: 90.4125,
  );
  test(
    'odd nights start the previous evening, Shawwal skips Eid and ends at six',
    () async {
      SharedPreferences.setMockInitialValues({
        'lang': 'en',
        'odd_nights': true,
      });
      final p = await SharedPreferences.getInstance();
      final start = ramadanStart(DateTime.utc(2027, 1), 0)!;
      final list = mealAlerts(p, city, start);
      expect(list.length, 5);
      for (int i = 0; i < 5; i++) {
        expect(list[i].text, contains('Night ${21 + 2 * i}'));
        expect(list[i].time.day, start.add(Duration(days: 19 + 2 * i)).day);
        expect(list[i].time.hour, inInclusiveRange(17, 20));
      }
      await p.setBool('odd_nights', false);
      await p.setBool('shawwal_alert', true);
      final now = start.add(const Duration(days: 27));
      final shawwal = mealAlerts(p, city, now);
      expect(shawwal, isNotEmpty);
      expect(islamicEvent(shawwal.first.time, 0, 'en').day, 2);
      expect(
        shawwal.every(
          (n) =>
              n.payload == 'shawwal' &&
              islamicEvent(n.time, 0, 'en').month == 10,
        ),
        isTrue,
      );
      await p.setStringList('shawwal_six_1448', ['2', '3', '4', '5', '6', '7']);
      expect(mealAlerts(p, city, now), isEmpty);
      await p.setBool('shawwal_alert', false);
      expect(mealEnabled(p), false);
    },
  );
  test(
    'widget counts plan confirmations independently from listening',
    () async {
      SharedPreferences.setMockInitialValues({
        'lang': 'en',
        'quran_heard_2027-02-09': ['1:1'],
      });
      final p = await SharedPreferences.getInstance();
      expect(widgetQuran(p), isNull);
      await p.setString('quran_plan_until', '2027-03-03');
      expect(widgetQuran(p), 'Quran 0%');
      await p.setStringList(
        'quran_plan_chapter_2',
        List.generate(63, (i) => '${i + 1}@2027-02-09'),
      );
      expect(widgetQuran(p), 'Quran 1%');
    },
  );
  test('assets: purity, debts, empty optional fields and missing price', () {
    expect(
      zakatNet(['১০০', '২০০', '300', '400', '50', '2', '120', '100'], 22),
      1170,
    );
    expect(zakatNet(['10', '', '', '', '', '', '', '20'], 24), 0);
    for (final v in ['', '0', 'NaN', '-2', 'Infinity']) {
      expect(zakatNet(['10', '', '', '', '', '2', v, ''], 22), isNull);
    }
  });
  test('spot conversion per gram and stale quote rejection', () async {
    final now = DateTime.utc(2026, 12, 30);
    final client = MockClient(
      (request) async => http.Response(
        jsonEncode(
          request.url.host == 'api.gold-api.com'
              ? {
                'currency': 'USD',
                'symbol': 'XAU',
                'price': 3110.34768,
                'updatedAt': now.toIso8601String(),
              }
              : {
                'base_code': 'USD',
                'result': 'success',
                'rates': {'BDT': 120},
                'time_last_update_unix': now.millisecondsSinceEpoch ~/ 1000,
              },
        ),
        200,
      ),
    );
    final q = await loadGold(client, 'BDT', now);
    expect(q.perGram, closeTo(12000, 0.001));
    await expectLater(
      loadGold(client, 'BDT', now.add(const Duration(days: 5))),
      throwsFormatException,
    );
  });
  test('all daily designs render distinct PNGs even on the last day', () async {
    final date = DateTime.utc(2027, 2, 10);
    final sizes = <int>{};
    for (final style in CardStyle.values) {
      final png = await renderRamadan(
        rows: [
          (
            date: date,
            fajr: date,
            maghrib: date.add(const Duration(hours: 12)),
          ),
        ],
        place: 'Dhaka',
        method: 'Karachi',
        strings: AppStrings('en'),
        format: RamadanFormat.today,
        year: 1448,
        day: 1,
        source: 'family',
        design: style,
      );
      expect(png.take(4), [137, 80, 78, 71]);
      sizes.add(png.length);
    }
    expect(sizes.length, 3);
  });
  testWidgets(
    'jamaat does not double-count prayers, summary is private by default',
    (t) async {
      SharedPreferences.setMockInitialValues({
        'prayer_tracker_2027-02-08': ['fajr'],
      });
      final p = await SharedPreferences.getInstance();
      await t.pumpWidget(
        MaterialApp(
          home: RamadanJournal(
            prefs: p,
            first: DateTime.utc(2027, 2, 8),
            days: 1,
            lang: 'en',
            city: 'dhaka',
            finished: true,
          ),
        ),
      );
      Future<void> press(String key) async {
        final f = find.byKey(Key(key));
        await t.scrollUntilVisible(
          f,
          170,
          scrollable: find.byType(Scrollable).first,
        );
        await t.pumpAndSettle();
        await t.tap(f);
        await t.pumpAndSettle();
      }

      await press('group_fajr');
      await press('dua_1');
      expect(
        p.getStringList('ramadan_private_2027-02-08'),
        containsAll(['group_fajr', 'dua:1']),
      );
      await press('summary_preview');
      final button = find.byKey(const Key('share_summary'));
      expect(t.widget<FilledButton>(button).onPressed, isNull);
      final chip = find.widgetWithText(FilterChip, 'In congregation');
      await t.tap(chip);
      await t.pumpAndSettle();
      expect(t.widget<FilledButton>(button).onPressed, isNotNull);
      expect(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('1 / 5'),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.text('Duas'),
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'asset form accepts Bengali digits and recalculates at narrow widths',
    (t) async {
      t.view.physicalSize = const Size(320, 720);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      await t.pumpWidget(const MaterialApp(home: ZakatEstimate(true)));
      await t.tap(find.byKey(const Key('asset_mode')));
      await t.pumpAndSettle();
      await t.enterText(find.byKey(const Key('asset_0')), '১০০০০');
      await t.enterText(find.byKey(const Key('asset_7')), '১০০০');
      await t.enterText(find.byType(TextFormField).first, '২০০০');
      await t.enterText(find.byType(TextFormField).last, '২.৫');
      await t.pumpAndSettle();
      expect(find.textContaining('২২৫.০০'), findsOneWidget);
      expect(t.takeException(), isNull);
    },
  );
}
