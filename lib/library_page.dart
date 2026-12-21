import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import 'article.dart';
import 'article_page.dart';
import 'reader_cache.dart';

class LibraryPage extends StatefulWidget {
  const LibraryPage({super.key});
  @override
  State<LibraryPage> createState() => _LibraryPageState();
}

class _LibraryPageState extends State<LibraryPage> {
  String group = 'bookmark';
  late Future<List<CacheEntry>> entries = ReaderCache.instance.entries(group);
  void show(String value) => setState(() {
    group = value;
    entries = ReaderCache.instance.entries(value);
  });

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Library')),
    body: Column(
      children: [
        SegmentedButton<String>(
          segments: const [
            ButtonSegment(value: 'bookmark', label: Text('Saved')),
            ButtonSegment(value: 'history', label: Text('Recent')),
          ],
          selected: {group},
          onSelectionChanged: (v) => show(v.single),
        ),
        Expanded(
          child: FutureBuilder<List<CacheEntry>>(
            future: entries,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return const Center(child: Text('Local library unavailable.'));
              }
              if (snapshot.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator());
              }
              final rows = snapshot.data!;
              if (rows.isEmpty) {
                return Center(
                  child: Text(
                    group == 'bookmark'
                        ? 'No saved articles.'
                        : 'No recently opened articles.',
                  ),
                );
              }
              return ListView.builder(
                itemCount: rows.length,
                itemBuilder: (context, index) {
                  final data = jsonDecode(rows[index].value);
                  final article = Article.fromJson(data['article']);
                  return ListTile(
                    title: Text(article.title),
                    subtitle: Text(article.source),
                    onTap: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ArticlePage(
                            article: article,
                            weekly: data['weekly'] == true,
                          ),
                        ),
                      );
                      if (mounted) show(group);
                    },
                  );
                },
              );
            },
          ),
        ),
      ],
    ),
  );
}
