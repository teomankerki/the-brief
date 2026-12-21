import 'package:flutter_test/flutter_test.dart';
import 'package:the_brief/article.dart';
import 'package:the_brief/feed_body.dart';
import 'package:the_brief/rss_service.dart';

void main() {
  test('Politico excludes video items but keeps reporting about video', () {
    for (final source in ['Politico US', 'Politico Europe']) {
      final stories = RssService().parse(
        source,
        '<rss><channel><item><title>Clip</title><link>/video/clip</link></item><item><title>Interview</title><link>/article/interview</link><category>Video</category></item><item><title>Video game policy</title><link>/article/video-game-policy</link></item></channel></rss>',
        Uri.parse('https://example.com/feed'),
      );
      expect(stories.single.title, 'Video game policy');
    }
  });

  test('RSS summary takes priority over feed full text', () {
    final body = feedBody(
      const Article(
        title: 'Example',
        source: 'Test',
        url: 'https://example.com/story',
        description: '<p>Feed summary</p>',
        content: '<p>Longer feed content</p>',
      ),
    );
    expect(body, contains('Feed summary'));
    expect(body, isNot(contains('Longer feed content')));
  });

  test('Feed markup cannot load external media or active content', () {
    final body = feedBody(
      const Article(
        title: 'Example',
        source: 'Test',
        url: 'https://example.com/story',
        content:
            '<p style="background:url(https://example.com/image)">Feed text</p>'
            '<img src="https://example.com/tracker"><iframe src="https://example.com/story"></iframe>'
            '<script>bad()</script><a href="javascript:bad()">Unsafe</a><a href="/original">Original</a>',
      ),
    );
    expect(body, contains('Feed text'));
    for (final blocked in [
      '<img',
      '<iframe',
      '<script',
      'style=',
      'javascript:',
    ]) {
      expect(body, isNot(contains(blocked)));
    }
    expect(body, contains('href="/original"'));
  });

  test('HTML news listings are rejected instead of scraped', () {
    expect(
      () => RssService().parse(
        'Test',
        '<html><body>News cards</body></html>',
        Uri.parse('https://example.com/feed'),
      ),
      throwsFormatException,
    );
  });
}
