import 'dart:convert';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// বুকমার্ক, তাসবিহ কাউন্টার ও নামাজের হিসাব এখানে থাকবে।
class AppDatabase {
  AppDatabase._();
  static final AppDatabase instance = AppDatabase._();
  Database? _db;
  Future<Database>? _opening;

  Future<Database> get db async {
    final existing = _db;
    if (existing != null) return existing;

    final opening = _opening ??= _open();
    try {
      final opened = await opening;
      _db = opened;
      return opened;
    } catch (_) {
      // Allow a later call to retry after a transient database-open failure.
      if (identical(_opening, opening)) _opening = null;
      rethrow;
    }
  }

  Future<bool> isBookmarked(String itemType, String itemId) async {
    final database = await db;
    final rows = await database.query(
      'bookmarks',
      columns: ['item_id'],
      where: 'item_type = ? AND item_id = ?',
      whereArgs: [itemType, itemId],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  Future<String?> getCachedSurahJson(int number) async {
    final database = await db;
    final rows = await database.query(
      'quran_surah_cache',
      columns: ['data'],
      where: 'number = ?',
      whereArgs: [number],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first['data'] as String?;
  }

  Future<void> cacheSurahJson(int number, Map<String, dynamic> data) async {
    final database = await db;
    await database.insert('quran_surah_cache', {
      'number': number,
      'data': jsonEncode(data),
      'updated_at': DateTime.now().toIso8601String(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<Map<String, Object?>>> getBookmarks() async {
    final database = await db;
    return database.query('bookmarks', orderBy: 'created_at DESC');
  }

  Future<int> bookmarkCount() async {
    final database = await db;
    final result = await database.rawQuery(
      'SELECT COUNT(*) AS total FROM bookmarks',
    );
    return (result.first['total'] as int?) ?? 0;
  }

  Future<void> setBookmarked({
    required String itemType,
    required String itemId,
    required bool bookmarked,
  }) async {
    final database = await db;
    if (bookmarked) {
      await database.insert('bookmarks', {
        'item_type': itemType,
        'item_id': itemId,
        'created_at': DateTime.now().toIso8601String(),
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    } else {
      await database.delete(
        'bookmarks',
        where: 'item_type = ? AND item_id = ?',
        whereArgs: [itemType, itemId],
      );
    }
  }

  Future<Map<String, Object>> exportPersonalData() async {
    final database = await db;
    return {
      'bookmarks': await database.query('bookmarks'),
      'tasbih': await database.query('tasbih'),
      'salat_log': await database.query('salat_log'),
    };
  }

  Future<void> restorePersonalData(Map<String, dynamic> data) async {
    final database = await db;
    final required = ['bookmarks', 'tasbih', 'salat_log'];
    if (required.any((key) => data[key] is! List)) {
      throw const FormatException('Backup database records are incomplete.');
    }
    await database.transaction((txn) async {
      for (final table in required) await txn.delete(table);
      for (final row in (data['bookmarks'] as List).cast<Map>()) {
        final type = row['item_type'],
            id = row['item_id'],
            created = row['created_at'];
        if (type is String && id is String && created is String)
          await txn.insert('bookmarks', {
            'item_type': type,
            'item_id': id,
            'created_at': created,
          });
      }
      for (final row in (data['tasbih'] as List).cast<Map>()) {
        if (row['key'] is String)
          await txn.insert('tasbih', {
            'key': row['key'],
            'present_count': row['present_count'] ?? 0,
            'total_count': row['total_count'] ?? 0,
            'target': row['target'] ?? 33,
          });
      }
      for (final row in (data['salat_log'] as List).cast<Map>()) {
        if (row['date'] is String && row['prayer'] is String)
          await txn.insert('salat_log', {
            'date': row['date'],
            'prayer': row['prayer'],
            'done': row['done'] ?? 0,
          });
      }
    });
  }

  Future<Database> _open() async {
    final path = p.join(await getDatabasesPath(), 'islamic_app.db');
    return openDatabase(
      path,
      version: 2,
      onCreate: (d, v) async {
        await d.execute('''CREATE TABLE bookmarks(
        item_type TEXT NOT NULL, item_id TEXT NOT NULL, created_at TEXT NOT NULL,
        PRIMARY KEY(item_type, item_id))''');
        await d.execute(
          '''CREATE TABLE tasbih(
        key TEXT PRIMARY KEY, present_count INTEGER NOT NULL DEFAULT 0,
        total_count INTEGER NOT NULL DEFAULT 0, target INTEGER NOT NULL DEFAULT 33)''',
        );
        await d.execute('''CREATE TABLE salat_log(
        date TEXT NOT NULL, prayer TEXT NOT NULL, done INTEGER NOT NULL DEFAULT 0,
        PRIMARY KEY(date, prayer))''');
        await d.execute(
          '''CREATE TABLE quran_surah_cache(
        number INTEGER PRIMARY KEY, data TEXT NOT NULL, updated_at TEXT NOT NULL)''',
        );
      },
      onUpgrade: (d, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await d.execute(
            '''CREATE TABLE quran_surah_cache(
          number INTEGER PRIMARY KEY, data TEXT NOT NULL, updated_at TEXT NOT NULL)''',
          );
        }
      },
    );
  }
}
