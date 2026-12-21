# The Brief

A compact RSS/Atom reader for Android, designed for small screens.

The app downloads configured feeds and displays publisher-supplied summaries
(or feed content when no summary is supplied). It does not retrieve article
webpages, scrape HTML news listings, or load embedded feed images and media.
**View original** opens the article on the publisher's website in an external browser.
Some publishers include full text in their feeds; this is still feed-provided
content, not webpage extraction.

## Sources and editions

Seven daily sources are configured: BirGün, YetkinReport, NL Times, Ars Technica,
Hacker News, Politico US, and Politico Europe. Additional RSS endpoints are listed
in `lib/news_sources.dart`; Weekly browsing is paused. HTML-only integrations
are not included. Feed availability and publisher terms can change.

The app checks the 09:00, 12:00, and 18:00 Europe/Amsterdam editions when opened.
Manual refresh is available. Hacker News keeps its ranking and shows five stories.
Feed requests respect robots policies and rate limits. Redirects are accepted only
when their target is another explicitly configured HTTPS feed. Unavailable feeds
show an error or their unexpired cached edition; there is no webpage fallback.

## Local storage

Daily feed snapshots expire after three days and recent-item history after thirty
days. Bookmarks persist until removed. The Android cache limits evictable data to
100 MiB, excluding bookmarks. Feed text can be translated on-device where supported.
The RSS version uses its own `brief_rss.db` database and `brief.rss.cache.` browser
namespace, so it does not read older reader-mode article caches or bookmarks.

## Development

Use Flutter 3.50.1, Dart 3.14, Java 17, and the Android SDK.

```sh
flutter pub get
flutter analyze
flutter test
flutter run
```

Android is the primary target. A Chrome preview uses direct feed requests and is
subject to publisher CORS restrictions; no publisher-page proxy is included.

```sh
flutter build apk --release
```

The default Android configuration uses a local debug signing key for development.
Configure a release key outside Git before distributing official APK releases.
Never commit signing keys, passwords, local databases, or saved feed exports.

## Content rights

RSS availability is not a blanket copyright license. Observe each publisher's
feed terms and permissions. This repository licenses the reader software, not
news articles, photographs, or other publisher material. No downloaded news
archive is bundled. See [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md).

## License

[MIT](LICENSE).
