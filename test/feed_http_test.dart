import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:the_brief/feed_http.dart';
import 'package:the_brief/news_sources.dart';
import 'package:the_brief/rss_service.dart';

void main() {
  final feed = Uri.parse(newsFeeds['BirGün']!.single);
  test('only configured feed endpoints are accepted', () {
    expect(allowedFeedUrl(feed), isTrue);
    for (final url in [
      'https://www.birgun.net/',
      'https://www.birgun.net/haber/example',
      '${feed.toString()}?url=https://example.com',
      'http://www.birgun.net/rss/kategori/siyaset-8',
      'https://user@www.birgun.net/rss/kategori/siyaset-8',
    ]) {
      expect(allowedFeedUrl(Uri.parse(url)), isFalse);
    }
  });

  test('fetch reads policy and feed without requesting article URLs', () async {
    final requests = <Uri>[];
    final client = MockClient((req) async {
      requests.add(req.url);
      if (req.url.path == '/robots.txt') {
        return http.Response('User-agent: *\nAllow: /', 200);
      }
      return http.Response(
        '<rss><channel><item><title>Example</title><link>https://www.birgun.net/haber/example</link><description>Summary</description></item></channel></rss>',
        200,
      );
    });
    final items = await RssService(client: client)
        .fetchFeed('BirGün', feed.toString());
    expect(items.single.description, 'Summary');
    expect(requests, [feed.resolve('/robots.txt'), feed]);
  });

  test('redirect to an article is blocked before requesting it', () async {
    final requests = <Uri>[];
    final client = MockClient((req) async {
      requests.add(req.url);
      if (req.url.path == '/robots.txt') return http.Response('', 404);
      return http.Response('', 302, headers: {'location': '/haber/example'});
    });
    await expectLater(
      FeedHttp.get(feed, client: client),
      throwsFormatException,
    );
    expect(requests, [feed.resolve('/robots.txt'), feed]);
  });

  test('robots restrictions prevent fetching a disallowed feed', () async {
    final requests = <Uri>[];
    final client = MockClient((req) async {
      requests.add(req.url);
      return http.Response('User-agent: *\nDisallow: /', 200);
    });
    await expectLater(
      FeedHttp.get(feed, client: client),
      throwsFormatException,
    );
    expect(requests, [feed.resolve('/robots.txt')]);
  });

  test('direct article requests are rejected without network access', () async {
    var calls = 0;
    final client = MockClient((_) async {
      calls++;
      return http.Response('', 200);
    });
    await expectLater(
      FeedHttp.get(
        Uri.parse('https://www.birgun.net/haber/example'),
        client: client,
      ),
      throwsFormatException,
    );
    expect(calls, 0);
  });
}
