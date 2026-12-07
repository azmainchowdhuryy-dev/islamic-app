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
        suggestedHanafi(country),
  );
}
