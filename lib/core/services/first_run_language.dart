import '../../features/home/models/prayer_location_preferences.dart';
import '../../features/home/services/prayer_calculator.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

const appLanguages = {
  'bn': 'বাংলা',
  'en': 'English',
  'ur': 'اردو',
  'hi': 'हिन्दी',
  'ar': 'العربية',
  'id': 'Bahasa Indonesia',
  'ms': 'Bahasa Melayu',
  'tr': 'Türkçe',
  'fr': 'Français',
};

const _channel = MethodChannel('com.azmain.islamic_app/startup');

const _pendingSetupKey = 'noor_first_run_pending_setup';

typedef InitialPrayerOptions =
    ({String country, PrayerCalculation method, NoorMadhhab? school});
Future<bool> saveFirstRunSetup(
  SharedPreferences prefs,
  String language,
  String city, {
  InitialPrayerOptions? options,
}) async {
  if (!appLanguages.containsKey(language) || city.isEmpty) return false;
  final pending = [
    language,
    city,
    if (options != null) ...[
      options.country,
      options.method.name,
      options.school?.name ?? '',
    ],
  ];
  if (!await prefs.setStringList(_pendingSetupKey, pending)) return false;
  return _finishSetup(prefs, pending);
}

Future<bool> _finishSetup(SharedPreferences prefs, List<String> pending) async {
  final language = pending.first, city = pending[1];
  if (pending.length == 5) {
    final country = pending[2];
    final method = PrayerCalculation.values.asNameMap()[pending[3]];
    final school = NoorMadhhab.values.asNameMap()[pending[4]];
    if (method == null ||
        country.isEmpty ||
        (school == null && pending[4].isNotEmpty)) {
      return false;
    }
    if (!await prefs.setInt(
      prayerPreferenceKey('home_calc_method', country),
      method.index,
    )) {
      return false;
    }
    if (!await saveMadhhab(prefs, country, school)) return false;
  }
  if (!await prefs.setString('home_city', city)) return false;
  if (!await prefs.setString('lang', language)) return false;
  await prefs.remove(_pendingSetupKey);
  return true;
}

/// Don't interrupt existing installs, including restored app preferences and
/// older versions that used the default language without saving its value.
Future<bool> needsFirstRunLanguagePicker(SharedPreferences prefs) async {
  final raw = prefs.get(_pendingSetupKey);
  final pending =
      raw is List && raw.every((v) => v is String) ? raw.cast<String>() : null;
  if (pending != null &&
      (pending.length == 2 || pending.length == 5) &&
      appLanguages.containsKey(pending.first) &&
      pending[1].isNotEmpty) {
    try {
      // The process may have shut down between writing location and language.
      return !await _finishSetup(prefs, pending);
    } on Exception {
      return true;
    }
  }
  if (prefs.getKeys().isNotEmpty ||
      kIsWeb ||
      defaultTargetPlatform != TargetPlatform.android) {
    return false;
  }
  try {
    return await _channel.invokeMethod<bool>('isFreshInstall') == true;
  } on PlatformException {
    return false;
  } on MissingPluginException {
    return false;
  }
}
