import 'dart:async';
import 'package:flutter/services.dart';
import '../../../core/localization/season.dart';
import '../../../core/localization/app_strings.dart';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Only confirmed ayahs from the current plan count, never audio or a page visit.
String? widgetQuran(SharedPreferences p) {
  if (!p.containsKey('quran_plan_until')) return null;
  final lang = p.getString('lang') ?? 'bn';
  int count = 0;
  for (int i = 1; i <= 114; i++) {
    count +=
        (p.getStringList('quran_plan_chapter_$i') ?? const <String>[])
            .toSet()
            .length;
  }
  final percent = (100 * count ~/ 6236).clamp(0, 100);
  final progress =
      count > 0 && percent == 0
          ? '<${AppStrings(lang).digits(1)}'
          : AppStrings(lang).digits(percent);
  return '${season(lang, "Quran")} $progress%';
}

Future<void> refreshPlanWidget(SharedPreferences p) async {
  final label = widgetQuran(p);
  if (label == null || label == p.getString('widget_plan_label')) return;
  try {
    await const MethodChannel(
      'noori/widget',
    ).invokeMethod<void>('progress', label);
    await p.setString('widget_plan_label', label);
  } on MissingPluginException {
    // No Android launcher on this platform.
  } on PlatformException {
    // The next full widget refresh will retry with the latest count.
  }
}

class QuranStreakNotice {
  const QuranStreakNotice({required this.streak, required this.isMilestone});

  final int streak;
  final bool isMilestone;
}

/// Local-first Quran reading metrics. A day qualifies after 10 distinct ayahs.
class QuranActivityTracker {
  QuranActivityTracker._();

  static final instance = QuranActivityTracker._();
  static const int ayahsRequiredForStreak = 10;
  static const milestoneDays = {7, 30, 50, 100, 150, 200, 300, 365};

  static const _qualifiedDaysKey = 'quran_activity_qualified_days';
  static const _shownMilestonesKey = 'quran_streak_milestones_shown';
  static const _lastNoticeDateKey = 'quran_streak_last_notice_date';

  Timer? _flushTimer;
  DateTime? _lastTick;
  bool _reading = false;
  final progressRevision = ValueNotifier<int>(0);
  SharedPreferences? _queuedPreferences;
  Future<void>? _readingWrites;

  String _dateKey(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

  // Use local calendar dates while avoiding 23/25-hour days in DST zones.
  DateTime _day(DateTime instant) =>
      DateTime.utc(instant.year, instant.month, instant.day);

  Future<T> _serialize<T>(
    Future<T> Function(SharedPreferences) operation,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    if (!identical(_queuedPreferences, prefs)) {
      _queuedPreferences = prefs;
      _readingWrites = null;
    }
    final previous = _readingWrites;
    final task =
        previous == null
            ? Future<T>.sync(() => operation(prefs))
            : previous.then((_) => operation(prefs));
    final finished = task.then<void>(
      (_) {},
      onError: (Object _, StackTrace __) {},
    );
    _readingWrites = finished;
    unawaited(
      finished.whenComplete(() {
        if (identical(_readingWrites, finished)) _readingWrites = null;
      }),
    );
    return task;
  }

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

  Future<void> recordListening(int surah, int ayah, {DateTime? now}) =>
      _serialize((prefs) async {
        final key = 'quran_heard_${_dateKey(now ?? DateTime.now())}';
        final ids = (prefs.getStringList(key) ?? <String>[]).toSet();
        if (ids.add('$surah:$ayah'))
          await prefs.setStringList(key, ids.toList());
      });

  Future<void> recordSurahListening(int surah) => _serialize((prefs) async {
    final key = 'quran_heard_surah_${_dateKey(DateTime.now())}';
    final ids = (prefs.getStringList(key) ?? <String>[]).toSet();
    if (ids.add('$surah')) await prefs.setStringList(key, ids.toList());
  });

  Future<void> recordAyah(int surah, int ayah, {DateTime? now}) {
    if (surah < 1 || surah > 114 || ayah < 1) {
      throw RangeError('Invalid Quran surah or ayah number.');
    }
    final today = _dateKey(now ?? DateTime.now());
    return _serialize((prefs) async {
      final id = '$surah:$ayah';
      // Only explicit confirmations reach this method. Keep legacy history
      // separate from a fresh plan and never infer a read from opening a page.
      final confirmed =
          (prefs.getStringList('quran_confirmed_$today') ?? <String>[]).toSet();
      if (confirmed.add(id))
        await prefs.setStringList('quran_confirmed_$today', confirmed.toList());
      if (prefs.containsKey('quran_plan_until')) {
        final key = 'quran_plan_chapter_$surah';
        final saved = prefs.getStringList(key) ?? <String>[];
        if (!saved.any((row) => row.startsWith('$ayah@'))) {
          await prefs.setStringList(key, [...saved, '$ayah@$today']);
          await refreshPlanWidget(prefs);
        }
      }
      final all =
          (prefs.getStringList('quran_activity_ayahs') ?? <String>[]).toSet();
      if (all.add(id)) {
        await prefs.setStringList('quran_activity_ayahs', all.toList()..sort());
        progressRevision.value++;
      }

      final dailyKey = 'quran_activity_ayahs_$today';
      final dailyAyahs = (prefs.getStringList(dailyKey) ?? <String>[]).toSet();
      if (dailyAyahs.add(id)) {
        await prefs.setStringList(dailyKey, dailyAyahs.toList()..sort());
      }

      if (dailyAyahs.length >= ayahsRequiredForStreak) {
        final days =
            (prefs.getStringList(_qualifiedDaysKey) ?? <String>[]).toSet();
        if (days.add(today)) {
          await prefs.setStringList(_qualifiedDaysKey, days.toList()..sort());
        }
      }
    });
  }

  int _streakEndingAt(DateTime day, Set<String> days) {
    var length = 0;
    while (days.contains(_dateKey(day.subtract(Duration(days: length))))) {
      length++;
    }
    return length;
  }

  /// A daily confirmation is consumed once per qualified local day.
  /// The celebratory design for each milestone appears only once per install,
  /// honoring the milestone keys saved by earlier releases.
  Future<QuranStreakNotice?> consumeTodayStreakNotice({DateTime? now}) {
    final day = _day(now ?? DateTime.now());
    final today = _dateKey(day);
    return _serialize((prefs) async {
      final days =
          (prefs.getStringList(_qualifiedDaysKey) ?? <String>[]).toSet();
      if (!days.contains(today) ||
          prefs.getString(_lastNoticeDateKey) == today) {
        return null;
      }
      final streak = _streakEndingAt(day, days);
      final shown =
          (prefs.getStringList(_shownMilestonesKey) ?? <String>[]).toSet();
      final isMilestone =
          milestoneDays.contains(streak) && shown.add('$streak');
      await prefs.setString(_lastNoticeDateKey, today);
      if (isMilestone) {
        await prefs.setStringList(_shownMilestonesKey, shown.toList()..sort());
      }
      return QuranStreakNotice(streak: streak, isMilestone: isMilestone);
    });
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
    final dailyKey = 'quran_activity_seconds_${_dateKey(previous)}';
    await prefs.setInt(dailyKey, (prefs.getInt(dailyKey) ?? 0) + seconds);
    await prefs.setInt(
      'quran_activity_lifetime_seconds',
      (prefs.getInt('quran_activity_lifetime_seconds') ?? 0) + seconds,
    );
  }

  Future<Map<int, Set<int>>> readAyahsBySurah() async {
    final prefs = await SharedPreferences.getInstance();
    if (identical(_queuedPreferences, prefs)) await _readingWrites;
    final result = <int, Set<int>>{};
    for (final id
        in prefs.getStringList('quran_activity_ayahs') ?? const <String>[]) {
      final parts = id.split(':');
      if (parts.length != 2) continue;
      final chapter = int.tryParse(parts[0]);
      final ayah = int.tryParse(parts[1]);
      if (chapter == null ||
          chapter < 1 ||
          chapter > 114 ||
          ayah == null ||
          ayah < 1)
        continue;
      result.putIfAbsent(chapter, () => <int>{}).add(ayah);
    }
    return result;
  }

  Future<Map<String, int>> summary({DateTime? now}) async {
    final prefs = await SharedPreferences.getInstance();
    if (identical(_queuedPreferences, prefs)) await _readingWrites;
    final day = _day(now ?? DateTime.now());
    final today = _dateKey(day);
    final todaySeconds = prefs.getInt('quran_activity_seconds_$today') ?? 0;
    final lifetime = prefs.getInt('quran_activity_lifetime_seconds') ?? 0;
    final ayahs = prefs.getStringList('quran_activity_ayahs') ?? <String>[];
    final days = (prefs.getStringList(_qualifiedDaysKey) ?? <String>[]).toSet();
    final sorted = days.toList()..sort();

    var longest = 0;
    var run = 0;
    DateTime? previous;
    for (final key in sorted) {
      final date = DateTime.tryParse('${key}T00:00:00Z');
      if (date == null || _dateKey(date) != key) continue;
      run =
          previous != null && date.difference(previous).inDays == 1
              ? run + 1
              : 1;
      if (run > longest) longest = run;
      previous = date;
    }

    final end =
        days.contains(today) ? day : day.subtract(const Duration(days: 1));
    return {
      'todayConfirmed':
          (prefs.getStringList('quran_confirmed_$today') ?? const <String>[])
              .length,
      'todayListened':
          (prefs.getStringList('quran_heard_$today') ?? const <String>[])
              .length,
      'todayFullAudio':
          (prefs.getStringList('quran_heard_surah_$today') ?? const <String>[])
              .length,
      'todaySeconds': todaySeconds,
      'lifetimeSeconds': lifetime,
      'currentStreak': _streakEndingAt(end, days),
      'longestStreak': longest,
      'ayahCount': ayahs.length,
      'todayAyahCount':
          (prefs.getStringList('quran_activity_ayahs_$today') ?? <String>[])
              .length,
      'ayahsRequiredForStreak': ayahsRequiredForStreak,
    };
  }
}
