import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _channel = MethodChannel('com.azmain.islamic_app/startup');

/// Don't interrupt existing installs, including restored app preferences and
/// older versions that used the default language without saving its value.
Future<bool> needsFirstRunLanguagePicker(SharedPreferences prefs) async {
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
