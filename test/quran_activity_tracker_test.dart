import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:islamic_app/features/settings/services/quran_activity_tracker.dart';

String dateKey(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('9 distinct ayahs do not qualify a reading day', () async {
    SharedPreferences.setMockInitialValues({});
    for (var ayah = 1; ayah <= 9; ayah++) {
      await QuranActivityTracker.instance.recordAyah(1, ayah);
    }

    final summary = await QuranActivityTracker.instance.summary();

    expect(summary['todayAyahCount'], 9);
    expect(summary['currentStreak'], 0);
    expect(summary['longestStreak'], 0);
  });

  test('10 distinct ayahs qualify exactly one streak day', () async {
    SharedPreferences.setMockInitialValues({});
    for (var ayah = 1; ayah <= 10; ayah++) {
      await QuranActivityTracker.instance.recordAyah(1, ayah);
    }

    final summary = await QuranActivityTracker.instance.summary();

    expect(summary['todayAyahCount'], 10);
    expect(summary['currentStreak'], 1);
    expect(summary['longestStreak'], 1);
  });

  test(
    're-reading the same ayah does not increase the daily distinct count',
    () async {
      SharedPreferences.setMockInitialValues({});
      for (var count = 0; count < 10; count++) {
        await QuranActivityTracker.instance.recordAyah(1, 1);
      }

      final summary = await QuranActivityTracker.instance.summary();

      expect(summary['todayAyahCount'], 1);
      expect(summary['currentStreak'], 0);
    },
  );

  test(
    'current streak remains active when the last qualified day was yesterday',
    () async {
      final today = DateTime.now();
      final yesterday = today.subtract(const Duration(days: 1));
      final twoDaysAgo = today.subtract(const Duration(days: 2));
      SharedPreferences.setMockInitialValues({
        'quran_activity_qualified_days': [
          dateKey(yesterday),
          dateKey(twoDaysAgo),
        ],
      });

      final summary = await QuranActivityTracker.instance.summary();

      expect(summary['currentStreak'], 2);
      expect(summary['longestStreak'], 2);
    },
  );

  final fixedDay = DateTime(2026, 12, 7, 12);
  final tracker = QuranActivityTracker.instance;

  test(
    'the 10th distinct ayah unlocks one daily notice, even with rapid writes',
    () async {
      SharedPreferences.setMockInitialValues({});
      await Future.wait([
        for (var ayah = 1; ayah <= 9; ayah++)
          tracker.recordAyah(94, ayah, now: fixedDay),
      ]);
      expect(await tracker.consumeTodayStreakNotice(now: fixedDay), isNull);
      await Future.wait([
        tracker.recordAyah(95, 1, now: fixedDay),
        tracker.recordAyah(95, 1, now: fixedDay),
      ]);
      final notices = await Future.wait([
        tracker.consumeTodayStreakNotice(now: fixedDay),
        tracker.consumeTodayStreakNotice(now: fixedDay),
        tracker.consumeTodayStreakNotice(now: fixedDay),
      ]);
      final notice = notices.whereType<QuranStreakNotice>().single;
      expect(notice.streak, 1);
      expect(notice.isMilestone, isFalse);
      expect((await tracker.summary(now: fixedDay))['todayAyahCount'], 10);
    },
  );

  test(
    'daily notices resume the next day; yesterday alone does not notify',
    () async {
      final yesterday = fixedDay.subtract(const Duration(days: 1));
      SharedPreferences.setMockInitialValues({
        'quran_activity_qualified_days': [dateKey(yesterday)],
        'quran_streak_last_notice_date': dateKey(yesterday),
      });
      expect(await tracker.consumeTodayStreakNotice(now: fixedDay), isNull);
      for (var ayah = 1; ayah <= 10; ayah++) {
        await tracker.recordAyah(2, ayah, now: fixedDay);
      }
      final notice = await tracker.consumeTodayStreakNotice(now: fixedDay);
      expect(notice?.streak, 2);
      expect(notice?.isMilestone, isFalse);
    },
  );

  for (final days in [7, 30, 50, 100, 150, 200, 300, 365]) {
    test('$days consecutive days trigger a milestone once', () async {
      SharedPreferences.setMockInitialValues({
        'quran_activity_qualified_days': [
          for (var n = 0; n < days; n++)
            dateKey(fixedDay.subtract(Duration(days: n))),
        ],
      });
      final notice = await tracker.consumeTodayStreakNotice(now: fixedDay);
      expect(notice?.streak, days);
      expect(notice?.isMilestone, isTrue);
      expect(await tracker.consumeTodayStreakNotice(now: fixedDay), isNull);
    });
  }

  test(
    'an already celebrated milestone keeps the normal daily confirmation',
    () async {
      SharedPreferences.setMockInitialValues({
        'quran_activity_qualified_days': [
          for (var n = 0; n < 7; n++)
            dateKey(fixedDay.subtract(Duration(days: n))),
        ],
        'quran_streak_milestones_shown': ['7'],
      });
      final notice = await tracker.consumeTodayStreakNotice(now: fixedDay);
      expect(notice?.streak, 7);
      expect(notice?.isMilestone, isFalse);
    },
  );

  test(
    'current streak includes today and consecutive qualified days',
    () async {
      final today = DateTime.now();
      final yesterday = today.subtract(const Duration(days: 1));
      SharedPreferences.setMockInitialValues({
        'quran_activity_qualified_days': [dateKey(today), dateKey(yesterday)],
      });

      final summary = await QuranActivityTracker.instance.summary();

      expect(summary['currentStreak'], 2);
      expect(summary['longestStreak'], 2);
    },
  );
}
