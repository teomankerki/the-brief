import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:the_brief/reader_cache.dart';

void main() {
  test(
    'SQLite round trip, expiry, library listing and bookmark removal',
    () async {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
      final dir = await Directory.systemTemp.createTemp('brief_cache_test');
      await databaseFactory.setDatabasesPath(dir.path);
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      addTearDown(() async {
        debugDefaultTargetPlatformOverride = null;
        await databaseFactory.deleteDatabase('${dir.path}/brief_rss.db');
        await databaseFactory.deleteDatabase('${dir.path}/brief.db');
        await dir.delete(recursive: true);
      });
      final legacy = await databaseFactory.openDatabase('${dir.path}/brief.db');
      await legacy.execute(
        'CREATE TABLE cache (id TEXT PRIMARY KEY, value TEXT NOT NULL, written INTEGER NOT NULL, expires INTEGER NOT NULL, bytes INTEGER NOT NULL)',
      );
      final now = DateTime.now();
      await legacy.insert(
        'cache',
        CacheEntry(
          'Old extracted article',
          now,
          now.add(const Duration(days: 365)),
        ).row('bookmark:legacy'),
      );
      await legacy.close();
      final cache = ReaderCache(limit: 20);
      expect(await cache.read('bookmark:legacy'), isNull);
      expect(await cache.entries('bookmark'), isEmpty);
      await cache.put('article:a', 'Reader text', const Duration(days: 7));
      await cache.put('history:a', 'History', const Duration(days: 30));
      await cache.put('bookmark:a', 'Saved', const Duration(days: 365));
      await cache.put('article:old', 'Old', const Duration(seconds: -1));
      await cache.prune();
      expect((await cache.read('article:a'))?.value, 'Reader text');
      expect(await cache.read('article:old'), isNull);
      expect((await cache.entries('history')).single.value, 'History');
      await cache.put('article:large', 'X' * 20, const Duration(days: 7));
      expect(await cache.read('article:a'), isNull);
      expect((await cache.read('bookmark:a'))?.value, 'Saved');
      await cache.remove('bookmark:a');
      expect(await cache.entries('bookmark'), isEmpty);
    },
  );
}
