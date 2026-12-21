import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

class CacheEntry {
  final String value;
  final DateTime written;
  final DateTime expires;
  CacheEntry(this.value, this.written, this.expires);

  Map<String, Object> row(String key) => {
    'id': key,
    'value': value,
    'written': written.millisecondsSinceEpoch,
    'expires': expires.millisecondsSinceEpoch,
    'bytes': utf8.encode(value).length,
  };

  factory CacheEntry.read(Map row) => CacheEntry(
    row['value'] as String,
    DateTime.fromMillisecondsSinceEpoch(row['written'] as int),
    DateTime.fromMillisecondsSinceEpoch(row['expires'] as int),
  );
}

class ReaderCache {
  static final instance = ReaderCache();
  final int limit;
  ReaderCache({this.limit = 100 * 1024 * 1024});
  static const prefix = 'brief.rss.cache.';
  bool get _native =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
  late final Future<Database> _db = openDatabase(
    'brief_rss.db',
    version: 1,
    onCreate: (db, _) => db.execute(
      'CREATE TABLE cache (id TEXT PRIMARY KEY, value TEXT NOT NULL, written INTEGER NOT NULL, expires INTEGER NOT NULL, bytes INTEGER NOT NULL)',
    ),
  );
  late final _prefs = SharedPreferencesAsync();

  Future<CacheEntry?> read(String key) async {
    CacheEntry? entry;
    if (_native) {
      final rows = await (await _db).query(
        'cache',
        where: 'id = ?',
        whereArgs: [key],
      );
      if (rows.isNotEmpty) entry = CacheEntry.read(rows.single);
    } else {
      final raw = await _prefs.getString(prefix + key);
      if (raw != null) entry = CacheEntry.read(jsonDecode(raw));
    }
    return entry != null && entry.expires.isAfter(DateTime.now())
        ? entry
        : null;
  }

  Future<void> put(String key, String value, Duration retention) async {
    final now = DateTime.now();
    final row = CacheEntry(value, now, now.add(retention)).row(key);
    if (_native) {
      await (await _db).transaction((txn) async {
        await txn.insert(
          'cache',
          row,
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
        await txn.delete(
          'cache',
          where: 'expires <= ?',
          whereArgs: [now.millisecondsSinceEpoch],
        );
        var size = Sqflite.firstIntValue(
          await txn.rawQuery(
            "SELECT COALESCE(SUM(bytes), 0) FROM cache WHERE id NOT LIKE 'bookmark:%'",
          ),
        )!;
        if (size > limit) {
          for (final old in await txn.query(
            'cache',
            columns: ['id', 'bytes'],
            where: "id NOT LIKE 'bookmark:%'",
            orderBy: 'written ASC, id ASC',
          )) {
            await txn.delete('cache', where: 'id = ?', whereArgs: [old['id']]);
            size -= old['bytes'] as int;
            if (size <= limit) break;
          }
        }
      });
    } else {
      await _prefs.setString(prefix + key, jsonEncode(row));
    }
  }

  Future<void> remove(String key) async {
    if (_native) {
      await (await _db).delete('cache', where: 'id = ?', whereArgs: [key]);
    } else {
      await _prefs.remove(prefix + key);
    }
  }

  Future<List<CacheEntry>> entries(String group) async {
    if (_native) {
      final rows = await (await _db).query(
        'cache',
        where: 'id LIKE ? AND expires > ?',
        whereArgs: ['$group:%', DateTime.now().millisecondsSinceEpoch],
        orderBy: 'written DESC',
      );
      return rows.map(CacheEntry.read).toList();
    }
    final result = <CacheEntry>[];
    for (final key in await _prefs.getKeys()) {
      if (!key.startsWith('$prefix$group:')) continue;
      final entry = await read(key.substring(prefix.length));
      if (entry != null) result.add(entry);
    }
    return result..sort((a, b) => b.written.compareTo(a.written));
  }

  Future<void> prune() async {
    if (_native) {
      await (await _db).delete(
        'cache',
        where: 'expires <= ?',
        whereArgs: [DateTime.now().millisecondsSinceEpoch],
      );
    } else {
      for (final key in await _prefs.getKeys()) {
        if (key.startsWith(prefix) &&
            await read(key.substring(prefix.length)) == null) {
          await _prefs.remove(key);
        }
      }
    }
  }
}
