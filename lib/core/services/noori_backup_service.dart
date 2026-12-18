import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../database/app_database.dart';

const _backupChannel = MethodChannel('noori/backup');
const _backupPrefixes = [
  'profile_',
  'home_',
  'notifications_',
  'adhkar_',
  'alert_',
  'jamaat_',
  'prayer_tracker_',
  'additional_prayer_tracker_',
  'daily_amal_',
  'quran_',
  'noor_quran_',
  'noor_saved_',
  'tasbih_',
  'asma_',
  'eid_',
  'friday_',
  'quran_activity_',
  'quran_streak_',
];
const _backupExact = {
  'lang',
  'theme',
  'font_scale',
  'active_tasbih',
  'tasbih_active',
  'noor_personal_profile_v1',
  'noor_personal_profile',
  'profile',
  'noor_saved_hadith_ids',
  'noor_saved_dua_ids',
};

class NooriBackupService {
  NooriBackupService._();
  static final instance = NooriBackupService._();
  Future<String> create(SharedPreferences prefs) async {
    final settings = <String, dynamic>{};
    for (final key in prefs.getKeys()) {
      if (!_backupExact.contains(key) && !_backupPrefixes.any(key.startsWith))
        continue;
      final value = prefs.get(key);
      if (value is bool ||
          value is int ||
          value is double ||
          value is String ||
          value is List<String>)
        settings[key] = value;
    }
    return jsonEncode({
      'format': 'noori-personal-backup',
      'version': 1,
      'created_at': DateTime.now().toUtc().toIso8601String(),
      'preferences': settings,
      'database': await AppDatabase.instance.exportPersonalData(),
    });
  }

  Future<bool> save(SharedPreferences prefs) async {
    final data = await create(prefs);
    return await _backupChannel.invokeMethod<bool>('save', data) ?? false;
  }

  Future<Map<String, dynamic>?> restore(SharedPreferences prefs) async {
    final raw = await _backupChannel.invokeMethod<String>('restore');
    if (raw == null) return null;
    if (raw.length > 20 * 1024 * 1024)
      throw const FormatException('Backup is larger than 20 MB.');
    final data = jsonDecode(raw);
    if (data is! Map<String, dynamic> ||
        data['format'] != 'noori-personal-backup' ||
        data['version'] != 1 ||
        data['preferences'] is! Map<String, dynamic> ||
        data['database'] is! Map<String, dynamic>)
      throw const FormatException('This is not a supported Noori backup.');
    final values = (data['preferences'] as Map<String, dynamic>);
    final remove =
        prefs
            .getKeys()
            .where(
              (key) =>
                  (_backupExact.contains(key) ||
                      _backupPrefixes.any(key.startsWith)) &&
                  !values.containsKey(key),
            )
            .toList();
    for (final key in remove) await prefs.remove(key);
    for (final e in values.entries) {
      if (_backupExact.contains(e.key) ||
          _backupPrefixes.any(e.key.startsWith)) {
        final v = e.value;
        if (v is bool)
          await prefs.setBool(e.key, v);
        else if (v is int)
          await prefs.setInt(e.key, v);
        else if (v is double)
          await prefs.setDouble(e.key, v);
        else if (v is String)
          await prefs.setString(e.key, v);
        else if (v is List && v.every((x) => x is String))
          await prefs.setStringList(e.key, v.cast<String>());
      }
    }
    await AppDatabase.instance.restorePersonalData(
      (data['database'] as Map).cast<String, dynamic>(),
    );
    return data;
  }
}
