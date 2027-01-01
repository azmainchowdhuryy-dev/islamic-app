import 'package:shared_preferences/shared_preferences.dart';

import '../services/prayer_calculator.dart';
import 'home_city.dart';

({PrayerCalculation method, bool hanafi}) prayerSettingsFor(
  SharedPreferences prefs,
  HomeCity city,
) {
  final country = city.countryCode;
  final index = prefs.getInt(prayerPreferenceKey('home_calc_method', country));
  final method =
      index != null && index >= 0 && index < PrayerCalculation.values.length
          ? PrayerCalculation.values[index]
          : suggestedPrayerCalculation(country);
  return (
    method: method,
    hanafi:
        prefs.getBool(prayerPreferenceKey('home_hanafi', country)) ??
        savedNoorMadhhab(prefs)?.hanafiAsr ??
        suggestedHanafi(country),
  );
}

enum NoorMadhhab {
  hanafi,
  shafii,
  maliki,
  hanbali;

  bool get hanafiAsr => this == hanafi;

  String label(bool bn) => switch (this) {
    hanafi => bn ? 'হানাফি' : 'Hanafi',
    shafii => bn ? 'শাফিঈ' : 'Shafi’i',
    maliki => bn ? 'মালিকি' : 'Maliki',
    hanbali => bn ? 'হাম্বলি' : 'Hanbali',
  };
}

const noorMadhhabPreference = 'profile_prayer_madhhab';

NoorMadhhab? savedNoorMadhhab(SharedPreferences prefs) {
  final name = prefs.getString(noorMadhhabPreference);
  for (final item in NoorMadhhab.values) {
    if (item.name == name) return item;
  }
  return null;
}

NoorMadhhab? effectiveMadhhab(SharedPreferences prefs, String country) {
  final saved = savedNoorMadhhab(prefs);
  final old = prefs.getBool(prayerPreferenceKey('home_hanafi', country));
  if (old == null || saved?.hanafiAsr == old) return saved;
  return old ? NoorMadhhab.hanafi : NoorMadhhab.shafii;
}

Future<bool> saveMadhhab(
  SharedPreferences prefs,
  String country,
  NoorMadhhab? choice,
) async {
  final ok =
      choice == null
          ? await prefs.remove(noorMadhhabPreference)
          : await prefs.setString(noorMadhhabPreference, choice.name);
  return ok && await prefs.remove(prayerPreferenceKey('home_hanafi', country));
}
