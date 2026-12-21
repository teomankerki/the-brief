import 'article.dart';

List<Article> selectHeadlines(String source, List<Article> items) {
  final unique = <String, Article>{};
  for (final item in items) {
    unique.putIfAbsent(item.url, () => item);
  }
  if (source == 'Hacker News') return unique.values.take(5).toList();
  if (unique.values.every((a) => a.publishedAt == null)) {
    return unique.values.toList();
  }
  return unique.values.toList()..sort(
    (a, b) => (b.publishedAt?.millisecondsSinceEpoch ?? 0).compareTo(
      a.publishedAt?.millisecondsSinceEpoch ?? 0,
    ),
  );
}
