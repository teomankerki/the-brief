import 'package:material_ui/material_ui.dart';

import 'editions.dart';
import 'headlines.dart';
import 'library_page.dart';
import 'reader_cache.dart';
import 'news_sources.dart';
import 'article.dart';

import 'dart:async';

import 'article_page.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  unawaited(refreshEditions());
  runApp(const BriefApp());
}

class BriefApp extends StatelessWidget {
  const BriefApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'The Brief',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF121212),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFFECECEC),
          surface: Color(0xFF121212),
          onSurface: Color(0xFFECECEC),
        ),
        dividerColor: const Color(0xFF303030),
        splashFactory: NoSplash.splashFactory,
      ),
      home: const BriefHome(),
    );
  }
}

class NewsSource {
  final String name;
  final String description;

  const NewsSource(this.name, this.description);
}

class NewsCategory {
  final String name;
  final List<NewsSource> sources;

  const NewsCategory(this.name, this.sources);
}

const dailyCategories = [
  NewsCategory('Turkish politics', [
    NewsSource('BirGün', 'Siyaset'),
    NewsSource('YetkinReport', 'Political analysis'),
  ]),
  NewsCategory('Netherlands & local', [
    NewsSource('NL Times', 'Netherlands in English'),
  ]),
  NewsCategory('Technology & engineering', [
    NewsSource('Ars Technica', 'AI · Biz & IT'),
    NewsSource('Hacker News', 'Top 5 stories'),
  ]),
  NewsCategory('International politics', [
    NewsSource('Politico US', 'United States'),
    NewsSource('Politico Europe', 'European politics'),
  ]),
];

Future<int>? _refreshingAll;
Future<int> refreshEditions({bool force = false}) {
  return _refreshingAll ??= _refreshAll(force: force).whenComplete(() {
    _refreshingAll = null;
  });
}

Future<int> _refreshAll({required bool force}) async {
  try {
    await ReaderCache.instance.prune();
  } catch (_) {}
  var failures = 0;
  for (final source in dailyCategories.expand((category) => category.sources)) {
    for (final feed in newsFeeds[source.name] ?? const <String>[]) {
      final result = await EditionService.instance.load(
        source.name,
        feed,
        weekly: false,
        force: force,
      );
      if (result.error != null) failures++;
    }
  }
  return failures;
}

class BriefHome extends StatelessWidget {
  const BriefHome({super.key});

  String get today {
    final now = DateTime.now();
    const weekdays = [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ];
    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];

    return '${weekdays[now.weekday - 1]}, '
        '${now.day} ${months[now.month - 1]}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
                  child: Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'the brief.',
                          style: TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -1.5,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(
                          Icons.collections_bookmark_outlined,
                          size: 20,
                        ),
                        tooltip: 'Saved and recent articles',
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const LibraryPage(),
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Refresh',
                        icon: const Icon(Icons.refresh, size: 21),
                        onPressed: () async {
                          final messenger = ScaffoldMessenger.of(context);
                          final failures = await refreshEditions(force: true);
                          if (messenger.mounted) {
                            messenger.showSnackBar(
                              SnackBar(
                                content: Text(
                                  failures == 0
                                      ? 'Headlines refreshed.'
                                      : '$failures feeds could not be refreshed.',
                                ),
                              ),
                            );
                          }
                        },
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text(
                    today.toUpperCase(),
                    style: const TextStyle(
                      fontSize: 10,
                      letterSpacing: 1.4,
                      color: Colors.grey,
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                const Expanded(child: DailyPage()),
                const Divider(height: 1),
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Center(
                    child: Text(
                      '${dailyCategories.expand((category) => category.sources).length} daily sources',
                      style: TextStyle(color: Colors.grey, fontSize: 10),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class DailyPage extends StatelessWidget {
  const DailyPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: dailyCategories.length,
      separatorBuilder: (_, _) => const Divider(height: 1),
      itemBuilder: (context, index) {
        final category = dailyCategories[index];

        return ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          childrenPadding: const EdgeInsets.only(bottom: 8),
          shape: const Border(),
          collapsedShape: const Border(),
          leading: Text(
            '0${index + 1}',
            style: const TextStyle(color: Colors.grey, fontSize: 11),
          ),
          title: Text(
            category.name,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
          ),
          subtitle: Text(
            '${category.sources.length} publications',
            style: const TextStyle(fontSize: 11, color: Colors.grey),
          ),
          children: category.sources.map((source) {
            return SourceTile(source: source);
          }).toList(),
        );
      },
    );
  }
}

class SourceTile extends StatelessWidget {
  final NewsSource source;

  const SourceTile({super.key, required this.source});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      dense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 3),
      title: Text(
        source.name,
        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
      ),
      subtitle: Text(
        newsFeeds.containsKey(source.name)
            ? source.description
            : 'Unavailable in reader',
        style: const TextStyle(fontSize: 11, color: Colors.grey),
      ),
      trailing: const Icon(Icons.chevron_right, size: 17, color: Colors.grey),
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => PublicationPage(source: source)),
        );
      },
    );
  }
}

class PublicationPage extends StatefulWidget {
  final NewsSource source;

  const PublicationPage({super.key, required this.source});

  @override
  State<PublicationPage> createState() => _PublicationPageState();
}

class _PublicationPageState extends State<PublicationPage> {
  List<Article> articles = [];
  List<String> errors = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    loadArticles(force: false);
  }

  Future<void> loadArticles({bool force = true}) async {
    setState(() {
      loading = true;
      errors = [];
    });

    final feeds = newsFeeds[widget.source.name] ?? [];
    final results = <Article>[];
    final failures = <String>[];

    for (final feed in feeds) {
      final result = await EditionService.instance.load(
        widget.source.name,
        feed,
        weekly: false,
        force: force,
      );
      results.addAll(result.items);
      if (result.error != null) failures.add('$feed\n${result.error}');
    }

    final sorted = selectHeadlines(widget.source.name, results);

    if (!mounted) return;

    setState(() {
      articles = sorted;
      errors = failures;
      loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final configured = newsFeeds.containsKey(widget.source.name);

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.source.name, style: const TextStyle(fontSize: 18)),
        backgroundColor: const Color(0xFF121212),
        actions: [
          IconButton(
            onPressed: loading || !configured ? null : loadArticles,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: buildContent(configured),
        ),
      ),
    );
  }

  Widget buildContent(bool configured) {
    if (!configured) {
      return const Center(
        child: Text(
          'RSS feed not connected yet.',
          style: TextStyle(color: Colors.grey),
        ),
      );
    }

    if (loading) {
      return const Center(
        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
      );
    }

    if (articles.isEmpty) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.article_outlined, color: Colors.grey, size: 32),
              const SizedBox(height: 16),
              Text(
                errors.isEmpty
                    ? 'No articles available.'
                    : 'Could not load news.',
              ),
              const SizedBox(height: 12),
              if (errors.isNotEmpty)
                Text(
                  errors.join('\n\n'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.grey, fontSize: 11),
                ),
              const SizedBox(height: 16),
              OutlinedButton(
                onPressed: loadArticles,
                child: const Text('Try again'),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: loadArticles,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(vertical: 8),
        itemCount: articles.length + (errors.isNotEmpty ? 1 : 0),
        separatorBuilder: (_, _) =>
            const Divider(height: 1, color: Color(0xFF303030)),
        itemBuilder: (context, index) {
          if (errors.isNotEmpty && index == 0) {
            return const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Some feeds could not be loaded.',
                style: TextStyle(color: Colors.grey),
              ),
            );
          }

          final article = articles[index - (errors.isNotEmpty ? 1 : 0)];

          return ListTile(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 8,
            ),
            title: Text(
              article.title,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w500,
                height: 1.4,
              ),
            ),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                article.source,
                style: const TextStyle(color: Colors.grey, fontSize: 11),
              ),
            ),
            trailing: const Icon(
              Icons.chevron_right,
              color: Colors.grey,
              size: 16,
            ),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ArticlePage(article: article, weekly: false),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
