import 'package:flutter_test/flutter_test.dart';
import 'package:the_brief/article.dart';
import 'package:the_brief/editions.dart';
import 'package:the_brief/headlines.dart';
import 'package:the_brief/rss_service.dart';

void main() {
  test('Amsterdam edition boundaries survive both DST transitions', () {
    expect(
      editionAt(DateTime.utc(2026, 3, 29, 6, 59)).toUtc(),
      DateTime.utc(2026, 3, 28, 17),
    );
    expect(
      editionAt(DateTime.utc(2026, 3, 29, 7)).toUtc(),
      DateTime.utc(2026, 3, 29, 7),
    );
    expect(editionAt(DateTime.utc(2026, 10, 25, 11)).hour, 12);
    expect(editionAt(DateTime.utc(2026, 10, 25, 17)).hour, 18);
  });

  test('RSS and Atom preserve links, byline, markup and time zone', () {
    expect(
      parseFeedDate('Thu, 03 Dec 2026 05:45:00 EST'),
      DateTime.utc(2026, 12, 3, 10, 45),
    );
    expect(
      parseFeedDate('3 December 2026 - 23:32', source: 'NL Times'),
      DateTime.utc(2026, 12, 3, 22, 32),
    );
    expect(
      parseFeedDate('3 July 2026 - 23:32', source: 'NL Times'),
      DateTime.utc(2026, 7, 3, 21, 32),
    );
    final rss = RssService();
    final base = Uri.parse('https://example.com/feed');
    final a = rss
        .parse(
          'Test',
          '<rss><channel><item><title>BirGün</title><link>/story</link><author>Yazar</author><description><![CDATA[<p>Text</p>]]></description><pubDate>Thu, 03 Dec 2026 10:30:00 +0300</pubDate></item></channel></rss>',
          base,
        )
        .single;
    expect(a.publishedAt, DateTime.utc(2026, 12, 3, 7, 30));
    expect(a.url, 'https://example.com/story');
    expect(a.author, 'Yazar');
    expect(a.description, '<p>Text</p>');
    final atom = rss
        .parse(
          'Test',
          '<feed><entry><link rel="self" href="/ignore"/><title>Story</title><link href="/article"/><updated>2026-12-03T08:00:00Z</updated></entry></feed>',
          base,
        )
        .single;
    expect(atom.url, 'https://example.com/article');
    expect(atom.publishedAt, DateTime.utc(2026, 12, 3, 8));
  });

  test('HN keeps rank and skips duplicate URLs', () {
    Article item(String title, String id) =>
        Article(title: title, source: 'Test', url: 'https://example.com/$id');
    final articles = List.generate(8, (i) => item('title $i', '$i'));
    expect(
      selectHeadlines('Hacker News', [articles.first, ...articles]),
      articles.take(5).toList(),
    );
  });
}
