import 'package:http/http.dart' as http;
import 'package:robots_txt/robots_txt.dart';

import 'news_sources.dart';

bool allowedFeedUrl(Uri uri) =>
    uri.scheme == 'https' &&
    uri.userInfo.isEmpty &&
    uri.port == 443 &&
    !uri.hasFragment &&
    newsFeeds.values.expand((urls) => urls).contains(uri.toString());

// Only configured feed URLs and their robots.txt policies may be requested.
// A redirect to a homepage, article, or unconfigured host fails closed.
class FeedHttp {
  static const agent = 'TheBrief';
  static final _nextRequest = <String, DateTime>{};

  static Future<http.Response> get(Uri uri, {http.Client? client}) async {
    if (!allowedFeedUrl(uri)) {
      throw const FormatException('Only configured HTTPS feeds are allowed.');
    }
    final transport = client ?? http.Client();
    final rules = <String, Robots>{};
    Future<http.Response> request(Uri target) async {
      final req = http.Request('GET', target)..followRedirects = false;
      if (!const bool.fromEnvironment('dart.library.js_interop')) {
        req.headers['User-Agent'] = agent;
      }
      return http.Response.fromStream(await transport.send(req))
          .timeout(const Duration(seconds: 20));
    }

    try {
      for (var hop = 0; hop < 6; hop++) {
        if (!allowedFeedUrl(uri)) {
          throw const FormatException('Redirect is not a configured feed.');
        }
        var robots = rules[uri.origin];
        if (robots == null) {
          final policy = await request(uri.resolve('/robots.txt'));
          if ([404, 410].contains(policy.statusCode)) {
            robots = Robots.parse('');
          } else if (policy.statusCode == 200 &&
              !policy.body.trimLeft().startsWith('<')) {
            robots = Robots.parse(policy.body);
          } else {
            throw const FormatException('Feed access policy unavailable.');
          }
          rules[uri.origin] = robots;
        }
        final path = uri.path + (uri.hasQuery ? '?${uri.query}' : '');
        if (!robots.verifyCanAccess(path, userAgent: agent)) {
          throw const FormatException('Publisher excludes this feed.');
        }
        final now = DateTime.now();
        final next = _nextRequest[uri.origin];
        if (next != null && next.isAfter(now)) {
          throw StateError('Publisher rate limit. Retry later.');
        }
        final delay = robots.rulesets
            .where((rule) => rule.appliesTo(agent))
            .fold<int>(
              0,
              (n, rule) => (rule.crawlDelaySeconds ?? 0) > n
                  ? rule.crawlDelaySeconds!
                  : n,
            );
        _nextRequest[uri.origin] = now.add(Duration(seconds: delay));
        final response = await request(uri);
        if ([429, 503].contains(response.statusCode)) {
          final seconds =
              int.tryParse(response.headers['retry-after'] ?? '') ?? 60;
          _nextRequest[uri.origin] = now.add(Duration(seconds: seconds));
        }
        if ({301, 302, 303, 307, 308}.contains(response.statusCode)) {
          final location = response.headers['location'];
          if (location == null) {
            throw const FormatException('Missing feed redirect.');
          }
          uri = uri.resolve(location);
          continue;
        }
        return response;
      }
      throw const FormatException('Too many feed redirects.');
    } finally {
      if (client == null) transport.close();
    }
  }
}
