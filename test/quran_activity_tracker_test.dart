import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:islamic_app/features/settings/services/quran_activity_tracker.dart';

String dateKey(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('current streak remains active when the last reading day was yesterday', () async {
    final today = DateTime.now();
    final yesterday = today.subtract(const Duration(days: 1));
    final twoDaysAgo = today.subtract(const Duration(days: 2));
    SharedPreferences.setMockInitialValues({
      'quran_activity_days': [dateKey(yesterday), dateKey(twoDaysAgo)],
    });

    final summary = await QuranActivityTracker.instance.summary();

    expect(summary['currentStreak'], 2);
    expect(summary['longestStreak'], 2);
  });

  test('current streak includes today and consecutive previous days', () async {
    final today = DateTime.now();
    final yesterday = today.subtract(const Duration(days: 1));
    SharedPreferences.setMockInitialValues({
      'quran_activity_days': [dateKey(today), dateKey(yesterday)],
    });

    final summary = await QuranActivityTracker.instance.summary();

    expect(summary['currentStreak'], 2);
    expect(summary['longestStreak'], 2);
  });
}
