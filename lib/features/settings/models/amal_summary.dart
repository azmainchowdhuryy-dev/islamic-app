import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/time/prayer_clock.dart';
import '../../../core/services/companion_schedule.dart';

const obligatory = ['fajr', 'dhuhr', 'asr', 'maghrib', 'isha'];
const namesBn = ['ফজর', 'যোহর', 'আসর', 'মাগরিব', 'এশা'];
const namesEn = ['Fajr', 'Dhuhr', 'Asr', 'Maghrib', 'Isha'];

String jamaatKey(String city, int index) =>
    'jamaat_${city}_${obligatory[index]}';

/// All dates are civil dates in the selected prayer city.
class AmalSummary {
  final List<int> prayers = [];
  late final Set<String> today;
  final List<int?> jamaat = [];
  int quranDays = 0;
  int dhikrDays = 0;
  int? next;
  bool tomorrow = false;
  (int, String)? nextGroup;
  int get total => prayers.fold(0, (sum, n) => sum + n);

  AmalSummary(SharedPreferences prefs, String city, DateTime now, int days) {
    assert(days > 0);
    for (var i = days - 1; i >= 0; i--) {
      final date = prayerDate(now, -i).toIso8601String().substring(0, 10);
      final done =
          (prefs.getStringList('prayer_tracker_$date') ?? const <String>[])
              .where(obligatory.contains)
              .toSet();
      if (i == 0) today = done;
      prayers.add(done.length);
      final amal = prefs.getStringList('daily_amal_$date') ?? const <String>[];
      if (amal.contains('quran') ||
          (prefs.getStringList('quran_activity_ayahs_$date') ??
                  const <String>[])
              .isNotEmpty) {
        quranDays++;
      }
      if (amal.any(const {'morning', 'evening', 'istighfar'}.contains)) {
        dhikrDays++;
      }
    }
    final minute = now.hour * 60 + now.minute;
    final times = MosqueTimes.load(prefs, city);
    final remaining = times.events(now).where((e) => e.$1 > minute);
    nextGroup =
        remaining.firstOrNull ?? times.events(prayerDate(now, 1)).firstOrNull;
    tomorrow = remaining.isEmpty && nextGroup != null;
    final idx = obligatory.indexOf(nextGroup?.$2 ?? '');
    next = idx < 0 ? null : idx;
    for (var i = 0; i < obligatory.length; i++) {
      final saved = times.daily[i];
      if (saved == null || saved < 0 || saved >= 1440) {
        jamaat.add(null);
        continue;
      }
      jamaat.add(saved);
    }
  }
}
