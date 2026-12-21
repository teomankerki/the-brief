import 'package:material_ui/material_ui.dart';
import 'package:flutter_widget_from_html_core/flutter_widget_from_html_core.dart';
import 'package:url_launcher/url_launcher.dart';

import 'dart:convert';

import 'article.dart';
import 'feed_body.dart';
import 'translation.dart';
import 'reader_cache.dart';

class ArticlePage extends StatefulWidget {
  final Article article;
  final bool weekly;

  const ArticlePage({super.key, required this.article, this.weekly = false});

  @override
  State<ArticlePage> createState() => _ArticlePageState();
}

class _ArticlePageState extends State<ArticlePage> {
  String body = '';
  String? english;
  bool showEnglish = true;
  bool translating = false;
  bool translationFailed = false;
  bool loading = true;
  bool bookmarked = false;
  bool saving = false;
  double fontSize = 16;

  Article get article => widget.article;

  @override
  void initState() {
    super.initState();
    loadArticle();
  }

  Future<void> loadArticle() async {
    final article = widget.article;
    final weekly = widget.weekly;
    body = feedBody(article);
    try {
      bookmarked =
          await ReaderCache.instance.read('bookmark:${article.url}') != null;
      await ReaderCache.instance.put(
        'history:${article.url}',
        jsonEncode({'article': article.toJson(), 'weekly': weekly}),
        const Duration(days: 30),
      );
    } catch (_) {}
    if (!mounted) return;
    setState(() => loading = false);
    if (needsEnglish(article) && english == null && body.isNotEmpty) {
      setState(() {
        translating = true;
        translationFailed = false;
      });
      try {
        final translated = await translateArticle(
          article,
          body,
          Duration(days: weekly ? 30 : 7),
        );
        if (mounted) {
          setState(() {
            english = translated;
            translationFailed = translated == null;
          });
        }
      } catch (_) {
        if (mounted) setState(() => translationFailed = true);
      } finally {
        if (mounted) setState(() => translating = false);
      }
    }
  }

  Future<void> toggleBookmark() async {
    setState(() => saving = true);
    try {
      final key = 'bookmark:${article.url}';
      if (bookmarked) {
        await ReaderCache.instance.remove(key);
      } else {
        await ReaderCache.instance.put(
          key,
          jsonEncode({'article': article.toJson(), 'weekly': widget.weekly}),
          DateTime.utc(9999).difference(DateTime.now()),
        );
      }
      if (mounted) setState(() => bookmarked = !bookmarked);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not update bookmark.')),
        );
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  Future<bool> openLink(String url) async {
    final uri = Uri.tryParse(article.url)?.resolve(url);

    if (uri == null || !['http', 'https'].contains(uri.scheme)) {
      return false;
    }

    return launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  void changeFontSize(double amount) {
    setState(() {
      fontSize = (fontSize + amount).clamp(12, 26).toDouble();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF121212),

      appBar: AppBar(
        backgroundColor: const Color(0xFF121212),
        title: Text(article.source, style: const TextStyle(fontSize: 14)),
        actions: [
          IconButton(
            tooltip: 'Smaller text',
            onPressed: () => changeFontSize(-1),
            icon: const Icon(Icons.text_decrease, size: 19),
          ),
          IconButton(
            tooltip: 'Larger text',
            onPressed: () => changeFontSize(1),
            icon: const Icon(Icons.text_increase, size: 19),
          ),
          IconButton(
            tooltip: bookmarked ? 'Remove bookmark' : 'Bookmark',
            onPressed: loading || saving || translating ? null : toggleBookmark,
            icon: Icon(
              bookmarked ? Icons.bookmark : Icons.bookmark_outline,
              size: 18,
            ),
          ),
        ],
      ),

      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  article.source.toUpperCase(),
                  style: const TextStyle(
                    color: Colors.grey,
                    fontSize: 10,
                    letterSpacing: 1.5,
                  ),
                ),

                const SizedBox(height: 12),

                Text(
                  article.title,
                  style: const TextStyle(
                    fontSize: 23,
                    fontWeight: FontWeight.w700,
                    height: 1.25,
                    letterSpacing: -0.5,
                  ),
                ),

                const SizedBox(height: 16),

                if (article.author.isNotEmpty) Text(article.author),
                if (article.publishedAt != null)
                  Text(
                    MaterialLocalizations.of(context)
                        .formatMediumDate(article.publishedAt!.toLocal()),
                  ),
                if (loading) ...[
                  const LinearProgressIndicator(
                    minHeight: 2,
                    color: Colors.white,
                    backgroundColor: Color(0xFF303030),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Loading feed item...',
                    style: TextStyle(color: Colors.grey, fontSize: 11),
                  ),
                ] else
                  Text(
                    'RSS CONTENT',
                    style: const TextStyle(
                      color: Colors.grey,
                      fontSize: 10,
                      letterSpacing: 1,
                    ),
                  ),

                const SizedBox(height: 12),

                const Divider(color: Color(0xFF303030)),

                const SizedBox(height: 12),

                if (translating) const Text('Translating on device...'),
                if (translationFailed)
                  const Text(
                    'English translation unavailable. Showing original.',
                  ),
                if (english != null)
                  TextButton(
                    onPressed: () => setState(() => showEnglish = !showEnglish),
                    child: Text(
                      showEnglish ? 'Read original' : 'Read in English',
                    ),
                  ),
                if (body.trim().isNotEmpty)
                  HtmlWidget(
                    showEnglish ? english ?? body : body,
                    baseUrl: Uri.tryParse(article.url),
                    textStyle: TextStyle(
                      color: const Color(0xFFD4D4D4),
                      fontSize: fontSize,
                      height: 1.65,
                    ),
                    onTapUrl: openLink,
                    customStylesBuilder: (element) {
                      switch (element.localName) {
                        case 'a':
                          return {'color': '#9ABBE8'};

                        case 'p':
                          return {'margin-bottom': '16px'};

                        case 'pre':
                          return {
                            'background-color': '#202020',
                            'padding': '10px',
                          };

                        case 'img':
                          return {'max-width': '100%'};
                      }

                      return null;
                    },
                  )
                else if (!loading)
                  Text(
                    isPoliticoVideo(article)
                        ? 'This video has no transcript in the feed. Open the original to watch.'
                        : 'No text supplied in this feed. Open the original to read the article.',
                    style: TextStyle(color: Colors.grey),
                  ),

                const SizedBox(height: 24),

                const Text(
                  'Showing publisher-supplied feed content. Read the full article on the original site.',
                  style: TextStyle(color: Colors.grey, fontSize: 12),
                ),

                const SizedBox(height: 12),

                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () => openLink(article.url),
                    icon: const Icon(Icons.open_in_new, size: 15),
                    label: const Text('View original'),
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
