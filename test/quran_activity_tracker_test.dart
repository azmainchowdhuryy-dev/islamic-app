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

  test('re-reading the same ayah does not increase the daily distinct count', () async {
    SharedPreferences.setMockInitialValues({});
    for (var count = 0; count < 10; count++) {
      await QuranActivityTracker.instance.recordAyah(1, 1);
    }

    final summary = await QuranActivityTracker.instance.summary();

    expect(summary['todayAyahCount'], 1);
    expect(summary['currentStreak'], 0);
  });

  test('current streak remains active when the last qualified day was yesterday', () async {
    final today = DateTime.now();
    final yesterday = today.subtract(const Duration(days: 1));
    final twoDaysAgo = today.subtract(const Duration(days: 2));
    SharedPreferences.setMockInitialValues({
      'quran_activity_qualified_days': [dateKey(yesterday), dateKey(twoDaysAgo)],
    });

    final summary = await QuranActivityTracker.instance.summary();

    expect(summary['currentStreak'], 2);
    expect(summary['longestStreak'], 2);
  });

  test('3-day streak milestone is returned once only', () async {
    final today = DateTime.now();
    final yesterday = today.subtract(const Duration(days: 1));
    final twoDaysAgo = today.subtract(const Duration(days: 2));
    SharedPreferences.setMockInitialValues({
      'quran_activity_qualified_days': [dateKey(today), dateKey(yesterday), dateKey(twoDaysAgo)],
    });
    expect(await QuranActivityTracker.instance.consumePendingStreakMilestone(), 3);
    expect(await QuranActivityTracker.instance.consumePendingStreakMilestone(), isNull);
  });

  test('non-milestone streak does not show a congratulations card', () async {
    final today = DateTime.now();
    final yesterday = today.subtract(const Duration(days: 1));
    SharedPreferences.setMockInitialValues({
      'quran_activity_qualified_days': [dateKey(today), dateKey(yesterday)],
    });
    expect(await QuranActivityTracker.instance.consumePendingStreakMilestone(), isNull);
  });

  test('current streak includes today and consecutive qualified days', () async {
    final today = DateTime.now();
    final yesterday = today.subtract(const Duration(days: 1));
    SharedPreferences.setMockInitialValues({
      'quran_activity_qualified_days': [dateKey(today), dateKey(yesterday)],
    });

    final summary = await QuranActivityTracker.instance.summary();

    expect(summary['currentStreak'], 2);
    expect(summary['longestStreak'], 2);
  });
}
