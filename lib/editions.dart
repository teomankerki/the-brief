import 'dart:convert';

import 'amsterdam.dart';

import 'package:timezone/timezone.dart' as tz;

import 'article.dart';
import 'feed_body.dart';
import 'reader_cache.dart';
import 'rss_service.dart';

DateTime editionAt(DateTime instant) {
  final local = tz.TZDateTime.from(instant, amsterdam);
  final hour = local.hour;
  return tz.TZDateTime(
    amsterdam,
    local.year,
    local.month,
    local.day - (hour < 9 ? 1 : 0),
    hour < 9 || hour >= 18
        ? 18
        : hour >= 12
        ? 12
        : 9,
  );
}

typedef FeedResult = ({List<Article> items, String? error});

class EditionService {
  static final instance = EditionService();
  final ReaderCache cache;
  final RssService rss;
  EditionService({ReaderCache? cache, RssService? rss})
    : cache = cache ?? ReaderCache.instance,
      rss = rss ?? RssService();
  final _pending = <String, Future<FeedResult>>{};

  Future<FeedResult> load(
    String source,
    String feed, {
    required bool weekly,
    bool force = false,
  }) {
    return _pending.putIfAbsent(
      feed,
      () => _load(source, feed, weekly, force).whenComplete(() {
        _pending.remove(feed);
      }),
    );
  }

  Future<FeedResult> _load(
    String source,
    String feed,
    bool weekly,
    bool force,
  ) async {
    CacheEntry? stored;
    List<Article> previous = [];
    try {
      stored = await cache.read('feed:$feed');
      if (stored != null) {
        previous = (jsonDecode(stored.value) as List)
            .map((e) => Article.fromJson(e))
            .where((article) => !isPoliticoVideo(article))
            .toList();
        if (!force && !stored.written.isBefore(editionAt(DateTime.now()))) {
          return (items: previous, error: null);
        }
      }
    } catch (_) {
      /* Network reading also works with unavailable local storage. */
    }
    try {
      final fresh = await rss.fetchFeed(source, feed);
      try {
        await cache.put(
          'feed:$feed',
          jsonEncode(fresh.map((e) => e.toJson()).toList()),
          Duration(days: weekly ? 30 : 3),
        );
      } catch (_) {
        /* Browser storage can reach its quota. */
      }
      return (items: fresh, error: null);
    } catch (e) {
      return (items: previous, error: e.toString());
    }
  }
}
