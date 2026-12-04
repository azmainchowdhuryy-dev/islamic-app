import 'dart:async';

import 'package:shared_preferences/shared_preferences.dart';

/// Local-first Quran reading metrics. A day qualifies after 10 distinct ayahs.
class QuranActivityTracker {
  QuranActivityTracker._();
  static final instance = QuranActivityTracker._();

  static const int ayahsRequiredForStreak = 10;

  Timer? _flushTimer;
  DateTime? _lastTick;
  bool _reading = false;

  String _dateKey(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  Future<void> startReading() async {
    if (_reading) return;
    _reading = true;
    _lastTick = DateTime.now();
    _flushTimer?.cancel();
    _flushTimer = Timer.periodic(const Duration(seconds: 15), (_) => _flush());
  }

  Future<void> stopReading() async {
    if (!_reading) return;
    _flushTimer?.cancel();
    _flushTimer = null;
    await _flush();
    _reading = false;
    _lastTick = null;
  }

  Future<void> recordAyah(int surah, int ayah) async {
    if (surah < 1 || surah > 114 || ayah < 1) {
      throw RangeError('Invalid Quran surah or ayah number.');
    }
    final prefs = await SharedPreferences.getInstance();
    final id = '$surah:$ayah';

    final all = (prefs.getStringList('quran_activity_ayahs') ?? <String>[]).toSet();
    if (all.add(id)) {
      await prefs.setStringList('quran_activity_ayahs', all.toList()..sort());
    }

    final today = _dateKey(DateTime.now());
    final dailyKey = 'quran_activity_ayahs_$today';
    final dailyAyahs = (prefs.getStringList(dailyKey) ?? <String>[]).toSet();
    dailyAyahs.add(id);
    await prefs.setStringList(dailyKey, dailyAyahs.toList()..sort());

    if (dailyAyahs.length >= ayahsRequiredForStreak) {
      final qualifiedDays = (prefs.getStringList('quran_activity_qualified_days') ??
              <String>[])
          .toSet();
      if (qualifiedDays.add(today)) {
        await prefs.setStringList(
          'quran_activity_qualified_days',
          qualifiedDays.toList()..sort(),
        );
      }
    }
  }

  /// Returns a newly reached milestone once, then records that it was shown.
  Future<int?> consumePendingStreakMilestone() async {
    const milestones = <int>[3, 7, 30, 50, 100, 200];
    final current = (await summary())['currentStreak'] ?? 0;
    if (!milestones.contains(current)) return null;
    final prefs = await SharedPreferences.getInstance();
    final shown = (prefs.getStringList('quran_streak_milestones_shown') ?? <String>[]).toSet();
    final key = current.toString();
    if (shown.contains(key)) return null;
    shown.add(key);
    await prefs.setStringList('quran_streak_milestones_shown', shown.toList()..sort((a, b) => int.parse(a).compareTo(int.parse(b))));
    return current;
  }

  Future<void> _flush() async {
    if (!_reading) return;
    final now = DateTime.now();
    final previous = _lastTick;
    _lastTick = now;
    if (previous == null) return;
    // Ignore long gaps caused by app suspension or device sleep.
    final seconds = now.difference(previous).inSeconds.clamp(0, 20);
    if (seconds <= 0) return;
    final prefs = await SharedPreferences.getInstance();
    final today = _dateKey(previous);
    final dailyKey = 'quran_activity_seconds_$today';
    await prefs.setInt(dailyKey, (prefs.getInt(dailyKey) ?? 0) + seconds);
    await prefs.setInt(
      'quran_activity_lifetime_seconds',
      (prefs.getInt('quran_activity_lifetime_seconds') ?? 0) + seconds,
    );
  }

  Future<Map<String, int>> summary() async {
    final prefs = await SharedPreferences.getInstance();
    final today = _dateKey(DateTime.now());
    final todaySeconds = prefs.getInt('quran_activity_seconds_$today') ?? 0;
    final lifetime = prefs.getInt('quran_activity_lifetime_seconds') ?? 0;
    final ayahs = prefs.getStringList('quran_activity_ayahs') ?? <String>[];
    final days = (prefs.getStringList('quran_activity_qualified_days') ??
            <String>[])
        .toSet();
    final sorted = days.toList()..sort();

    var current = 0;
    var longest = 0;
    var run = 0;
    DateTime? previous;
    for (final key in sorted) {
      final parts = key.split('-').map(int.parse).toList();
      final date = DateTime(parts[0], parts[1], parts[2]);
      run = previous != null && date.difference(previous).inDays == 1
          ? run + 1
          : 1;
      if (run > longest) longest = run;
      previous = date;
    }

    final now = DateTime.now();
    final yesterday = _dateKey(now.subtract(const Duration(days: 1)));
    if (days.contains(today)) {
      current = 1;
      while (days.contains(_dateKey(now.subtract(Duration(days: current))))) {
        current++;
      }
    } else if (days.contains(yesterday)) {
      current = 1;
      final yesterdayDate = DateTime(now.year, now.month, now.day)
          .subtract(const Duration(days: 1));
      while (days.contains(
        _dateKey(yesterdayDate.subtract(Duration(days: current))),
      )) {
        current++;
      }
    }

    return {
      'todaySeconds': todaySeconds,
      'lifetimeSeconds': lifetime,
      'currentStreak': current,
      'longestStreak': longest,
      'ayahCount': ayahs.length,
      'todayAyahCount':
          (prefs.getStringList('quran_activity_ayahs_$today') ?? <String>[])
              .length,
      'ayahsRequiredForStreak': ayahsRequiredForStreak,
    };
  }
}
