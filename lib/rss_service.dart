import 'feed_body.dart';
import 'feed_http.dart';

import 'package:http/http.dart' as http;

import 'amsterdam.dart';

import 'package:timezone/timezone.dart' as tz;

import 'package:xml/xml.dart';

import 'article.dart';

import 'dart:convert';

import 'package:intl/intl.dart';

class RssService {
  final http.Client? client;
  RssService({this.client});
  Future<List<Article>> fetchFeed(String source, String feedUrl) async {
    final response = await FeedHttp.get(
      Uri.parse(feedUrl),
      client: client,
    ).timeout(const Duration(seconds: 20));

    if (response.statusCode != 200) {
      throw Exception('HTTP error: ${response.statusCode}');
    }

    final body = utf8.decode(response.bodyBytes);
    final base = Uri.parse(feedUrl);
    return parse(source, body, base);
  }

  List<Article> parse(String source, String xml, Uri base) {
    final document = XmlDocument.parse(xml);

    if (!{'rss', 'feed', 'RDF'}.contains(document.rootElement.name.local)) {
      throw const FormatException('Publisher response is not a news feed.');
    }

    final items = document.descendants.whereType<XmlElement>().where(
      (element) =>
          element.name.local == 'item' || element.name.local == 'entry',
    );

    final isPolitico = source == 'Politico US' || source == 'Politico Europe';
    return items
        .where(
          (item) =>
              !isPolitico ||
              !item.childElements.any(
                (e) =>
                    e.name.local == 'category' &&
                    {'video', 'videos'}.contains(
                      (e.getAttribute('term') ?? e.innerText)
                          .trim()
                          .toLowerCase(),
                    ),
              ),
        )
        .map((item) {
          String read(String name) {
            for (final element in item.childElements) {
              if (element.name.local == name) {
                return element.innerText.trim();
              }
            }
            return '';
          }

          String link = read('link');

          for (final element in item.childElements) {
            if (element.name.local == 'link') {
              final href = element.getAttribute('href');
              final rel = element.getAttribute('rel');

              if (href != null && (rel == null || rel == 'alternate')) {
                link = href;
                break;
              }
            }
          }

          final description = read('description').isNotEmpty
              ? read('description')
              : read('summary');

          final content = read('encoded').isNotEmpty
              ? read('encoded')
              : read('content');

          final date = read('published').isNotEmpty
              ? read('published')
              : read('pubDate');

          return Article(
            language:
                item.getAttribute('xml:lang') ??
                document.rootElement.getAttribute('xml:lang') ??
                document.findAllElements('language').firstOrNull?.innerText ??
                '',
            title: read('title'),
            source: source,
            url: link.isEmpty
                ? ''
                : Uri.tryParse(link) == null
                ? ''
                : base.resolve(link).toString(),
            author: read('creator').isNotEmpty
                ? read('creator')
                : read('author'),
            description: description,
            content: content,
            publishedAt: parseFeedDate(
              date.isEmpty ? read('updated') : date,
              source: source,
            ),
          );
        })
        .where((article) {
          return !isPoliticoVideo(article) &&
              article.title.isNotEmpty &&
              ['https', 'http'].contains(Uri.tryParse(article.url)?.scheme);
        })
        .toList();
  }
}

DateTime? parseFeedDate(String raw, {String? source}) {
  if (source == 'NL Times') {
    final local = DateFormat(
      'd MMMM yyyy - HH:mm',
      'en_US',
    ).tryParseStrict(raw, true);
    if (local != null) {
      return tz.TZDateTime(
        amsterdam,
        local.year,
        local.month,
        local.day,
        local.hour,
        local.minute,
      ).toUtc();
    }
  }
  final iso = DateTime.tryParse(raw);
  if (iso != null) return iso;
  final match = RegExp(
    r'^(?:[A-Za-z]{3}, )?(\d{1,2} [A-Za-z]{3} \d{4} \d{2}:\d{2}:\d{2}) (GMT|UTC|EST|EDT|CST|CDT|MST|MDT|PST|PDT|[+-]\d{4})$',
  ).firstMatch(raw);
  if (match == null) return null;
  try {
    final date = DateFormat(
      'd MMM yyyy HH:mm:ss',
      'en_US',
    ).parseStrict(match[1]!, true);
    final zone = match[2]!;
    const offsets = {
      'GMT': 0,
      'UTC': 0,
      'EST': -5,
      'EDT': -4,
      'CST': -6,
      'CDT': -5,
      'MST': -7,
      'MDT': -6,
      'PST': -8,
      'PDT': -7,
    };
    if (offsets.containsKey(zone)) {
      return date.subtract(Duration(hours: offsets[zone]!));
    }
    final offset = Duration(
      hours: int.parse(zone.substring(1, 3)),
      minutes: int.parse(zone.substring(3)),
    );
    return zone.startsWith('+') ? date.subtract(offset) : date.add(offset);
  } on FormatException {
    return null;
  }
}
