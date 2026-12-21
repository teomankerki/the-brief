import 'package:flutter_test/flutter_test.dart';
import 'package:the_brief/article.dart';
import 'package:the_brief/editions.dart';
import 'package:the_brief/reader_cache.dart';
import 'package:the_brief/rss_service.dart';

class MemoryCache extends ReaderCache {
  final entriesByKey = <String, CacheEntry>{};
  @override
  Future<CacheEntry?> read(String key) async => entriesByKey[key];
  @override
  Future<void> put(String key, String value, Duration retention) async {
    final now = DateTime.now();
    entriesByKey[key] = CacheEntry(value, now, now.add(retention));
  }
}

class TestFeeds extends RssService {
  int calls = 0;
  bool offline = false;
  @override
  Future<List<Article>> fetchFeed(String source, String feedUrl) async {
    calls++;
    if (offline) throw StateError('offline');
    return [
      Article(title: 'Latest', source: source, url: 'https://example.test/a'),
    ];
  }
}

void main() {
  test('concurrent opens share one request, cached edition survives offline refresh', () async {
    final cache = MemoryCache(), feeds = TestFeeds();
    final editions = EditionService(cache: cache, rss: feeds);
    Future<FeedResult> load({bool force = false}) =>
        editions.load('News', 'feed', weekly: false, force: force);
    final simultaneous = await Future.wait([load(), load()]);
    expect(simultaneous.first.items.single.title, 'Latest');
    expect(feeds.calls, 1);
    expect((await load()).items.single.title, 'Latest');
    expect(feeds.calls, 1);
    feeds.offline = true;
    final failed = await load(force: true);
    expect(failed.error, isNotNull);
    expect(failed.items.single.title, 'Latest');
    expect(feeds.calls, 2);
  });
}
