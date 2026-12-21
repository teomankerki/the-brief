import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:the_brief/main.dart';
import 'package:the_brief/article.dart';
import 'package:the_brief/article_page.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets(
    'opening feed text does not request article pages or embedded images',
    (tester) async {
      var requests = 0;
      await HttpOverrides.runZoned(
        () async {
          await tester.pumpWidget(
            const MaterialApp(
              home: ArticlePage(
                article: Article(
                  title: 'Feed item',
                  source: 'Test',
                  url: 'https://example.com/article',
                  description: '<p>Feed summary</p><img src="https://example.com/tracker">',
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(find.text('Feed summary', findRichText: true), findsOneWidget);
          expect(find.text('View original'), findsOneWidget);
          expect(find.text('Retry'), findsNothing);
          expect(tester.takeException(), isNull);
        },
        createHttpClient: (_) {
          requests++;
          throw StateError('Reader must not request the network');
        },
      );
      expect(requests, 0);
    },
  );

  testWidgets('small-screen reader shows publisher excerpt and original link', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(480, 854);
    tester.view.devicePixelRatio = 1.5;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      const MaterialApp(
        home: ArticlePage(
          article: Article(
            title: 'A headline',
            source: 'Sifted',
            url: 'https://sifted.eu/example',
            description: 'Publisher excerpt',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('RSS CONTENT'), findsOneWidget);
    expect(find.text('View original'), findsOneWidget);
    expect(find.text('Publisher excerpt', findRichText: true), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('browse daily categories while Weekly is paused', (tester) async {
    await tester.pumpWidget(const BriefApp());
    await tester.tap(find.text('Turkish politics'));
    await tester.pumpAndSettle();
    expect(find.text('BirGün'), findsOneWidget);
    expect(find.text('Weekly'), findsNothing);
    expect(find.text('7 daily sources'), findsOneWidget);
  });
}
