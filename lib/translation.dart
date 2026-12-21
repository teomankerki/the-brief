import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:google_mlkit_translation/google_mlkit_translation.dart';
import 'package:html/dom.dart';
import 'package:html/parser.dart';

import 'article.dart';
import 'reader_cache.dart';

bool needsEnglish(Article article) =>
    article.source == 'Innovation Origins' &&
    (article.language.toLowerCase().startsWith('nl') ||
        Uri.tryParse(article.url)?.pathSegments.firstOrNull == 'nl');

Future<String?> translateArticle(
  Article article,
  String original,
  Duration retention,
) async {
  if (kIsWeb ||
      defaultTargetPlatform != TargetPlatform.android ||
      !needsEnglish(article) ||
      original.trim().isEmpty) {
    return null;
  }
  final key = 'translation:${article.url}';
  try {
    final entry = await ReaderCache.instance.read(key);
    if (entry != null) {
      final saved = jsonDecode(entry.value);
      if (saved['original'] == original) return saved['english'];
    }
  } catch (_) {}
  final translator = OnDeviceTranslator(
    sourceLanguage: TranslateLanguage.dutch,
    targetLanguage: TranslateLanguage.english,
  );
  try {
    final manager = OnDeviceTranslatorModelManager();
    if (!await manager.isModelDownloaded('nl')) {
      await manager.downloadModel('nl');
    }
    final fragment = parseFragment(original);
    Future<void> visit(Node node) async {
      if (node is Text && node.data.trim().isNotEmpty) {
        final raw = node.data;
        node.data = raw.replaceFirst(
          raw.trim(),
          await translator.translateText(raw.trim()),
        );
      } else if (node is! Element ||
          !{'code', 'pre', 'style', 'script'}.contains(node.localName)) {
        for (final child in node.nodes) {
          await visit(child);
        }
      }
    }

    await visit(fragment);
    final english = fragment.outerHtml;
    try {
      await ReaderCache.instance.put(
        key,
        jsonEncode({'original': original, 'english': english}),
        retention,
      );
    } catch (_) {}
    return english;
  } finally {
    await translator.close();
  }
}
