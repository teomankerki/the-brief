import 'package:html/parser.dart' as html;

import 'article.dart';

// Display only publisher-supplied feed text. No webpage fetches or embedded media.
String feedBody(Article article) {
  final markup = article.description.trim().isNotEmpty
      ? article.description
      : article.content;
  final fragment = html.parseFragment(markup);
  for (final element in fragment.querySelectorAll(
    'script,style,iframe,object,embed,form,input,button,link,meta,img,picture,source,video,audio,svg',
  )) {
    element.remove();
  }
  for (final element in fragment.querySelectorAll('*')) {
    element.attributes.removeWhere(
      (name, _) => !{'href', 'title', 'colspan', 'rowspan'}.contains(name),
    );
    final href = element.attributes['href'];
    if (href != null) {
      final uri = Uri.tryParse(article.url)?.resolve(href);
      if (uri == null || !{'https', 'http'}.contains(uri.scheme)) {
        element.attributes.remove('href');
      }
    }
  }
  return fragment.outerHtml;
}

bool isPoliticoVideo(Article article) {
  if (article.source != 'Politico US' && article.source != 'Politico Europe') {
    return false;
  }
  final parts = Uri.tryParse(article.url)?.pathSegments ?? [];
  return parts.any((part) => part == 'video' || part == 'videos');
}
