class Article {
  final String title;
  final String author;
  final String language;
  final String source;
  final String url;
  final String description;
  final String content;
  final DateTime? publishedAt;

  const Article({
    required this.title,
    required this.source,
    required this.url,
    this.description = '',
    this.author = '',
    this.language = '',
    this.content = '',
    this.publishedAt,
  });

  Map<String, dynamic> toJson() => {
    'title': title,
    'source': source,
    'url': url,
    'author': author,
    'language': language,
    'description': description,
    'content': content,
    'publishedAt': publishedAt?.toIso8601String(),
  };

  factory Article.fromJson(Map<String, dynamic> json) => Article(
    title: json['title'],
    source: json['source'],
    url: json['url'],
    language: json['language'] ?? '',
    author: json['author'] ?? '',
    description: json['description'] ?? '',
    content: json['content'] ?? '',
    publishedAt: DateTime.tryParse(json['publishedAt'] ?? ''),
  );
}
