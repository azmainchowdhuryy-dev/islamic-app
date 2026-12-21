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

Future<bool> saveFirstRunSetup(
  SharedPreferences prefs,
  String language,
  String city,
) async {
  if (!appLanguages.containsKey(language) || city.isEmpty) return false;
  if (!await prefs.setStringList(_pendingSetupKey, [language, city]))
    return false;
  return _finishSetup(prefs, language, city);
}

Future<bool> _finishSetup(
  SharedPreferences prefs,
  String language,
  String city,
) async {
  if (!await prefs.setString('home_city', city)) return false;
  if (!await prefs.setString('lang', language)) return false;
  await prefs.remove(_pendingSetupKey);
  return true;
}

/// Don't interrupt existing installs, including restored app preferences and
/// older versions that used the default language without saving its value.
Future<bool> needsFirstRunLanguagePicker(SharedPreferences prefs) async {
  final pending = prefs.get(_pendingSetupKey);
  if (pending case [
    final String language,
    final String city,
  ] when appLanguages.containsKey(language) && city.isNotEmpty) {
    try {
      // The process may have shut down between writing location and language.
      return !await _finishSetup(prefs, language, city);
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
