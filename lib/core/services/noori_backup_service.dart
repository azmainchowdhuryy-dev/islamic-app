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

  static const _device = MethodChannel('noori/device');

  Future<bool> save(SharedPreferences prefs, {required String password}) async {
    final raw = utf8.encode(await create(prefs));
    if (password.length < 10 || password.length > 256)
      throw const FormatException('Invalid password length');
    final cipher = await _device.invokeMethod<Uint8List>('seal', {
      'data': raw,
      'pass': password,
    });
    if (cipher == null || cipher.isEmpty)
      throw const FormatException('Backup not protected');
    final file = jsonEncode({
      'format': 'noori-protected-v1',
      'data': base64Encode(cipher),
    });
    return await _backupChannel.invokeMethod<bool>('save', file) ?? false;
  }

  Future<Map<String, dynamic>?> restore(
    SharedPreferences prefs, {
    required Future<String?> Function() requestPassword,
    required Future<bool> Function() confirmLegacy,
  }) async {
    final raw = await _backupChannel.invokeMethod<String>('restore');
    if (raw == null) return null;
    if (raw.length > 28 * 1024 * 1024)
      throw const FormatException('Backup size exceeded');
    dynamic data = jsonDecode(raw);
    if (data is Map && data['format'] == 'noori-protected-v1') {
      final pass = await requestPassword();
      if (pass == null) return null;
      final plain = await _device.invokeMethod<Uint8List>('open', {
        'data': base64Decode(data['data'] as String),
        'pass': pass,
      });
      if (plain == null) throw const FormatException('Invalid backup');
      data = jsonDecode(utf8.decode(plain));
    } else if (data is Map && data['format'] == 'noori-personal-backup') {
      if (!await confirmLegacy()) return null;
    }
    if (data is! Map<String, dynamic> ||
        data['format'] != 'noori-personal-backup' ||
        data['version'] != 1 ||
        data['preferences'] is! Map<String, dynamic> ||
        data['database'] is! Map<String, dynamic>)
      throw const FormatException('This is not a supported Noori backup.');
    final values = (data['preferences'] as Map<String, dynamic>);
    final database = data['database'] as Map<String, dynamic>;
    for (final table in ['bookmarks', 'tasbih', 'salat_log']) {
      final rows = database[table];
      if (rows is! List || rows.any((row) => row is! Map))
        throw const FormatException('Invalid records');
      for (final row in rows) {
        final fields = switch (table) {
          'bookmarks' => ['item_id', 'item_type', 'created_at'],
          'tasbih' => ['key'],
          _ => ['date', 'prayer'],
        };
        if (fields.any((k) => row[k] is! String))
          throw const FormatException('Incomplete record');
      }
    }
    for (final e in values.entries) {
      final v = e.value;
      if (!(v is num ||
          v is bool ||
          v is String ||
          v is List && v.every((x) => x is String))) {
        throw const FormatException('Invalid preference');
      }
      final previous = prefs.get(e.key);
      if (previous != null &&
          previous.runtimeType != v.runtimeType &&
          !(previous is List && v is List)) {
        throw const FormatException('Incompatible preference');
      }
    }
    // Validate before touching preferences. SQLite rolls back invalid records atomically.
    await AppDatabase.instance.restorePersonalData(database);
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
    return data;
  }
}
