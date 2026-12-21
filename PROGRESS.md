# RSS-only scope

- Feed-only loading with configured HTTPS URL allowlisting and XML root validation.
- No article-page extraction, HTML news listings, or publisher-page proxy.
- Feed summaries preferred; publisher-supplied feed content used when no summary exists.
- Embedded media and active markup removed before rendering.
- External browser links for original articles.
- Separate RSS storage prevents reusing old extracted article caches and bookmarks.
- Tests cover RSS/Atom parsing, request boundaries, rejected article redirects,
  publisher access policies, feed sanitization, editions, caching, and the reader UI.

Live feed availability and publisher content permissions are not guaranteed by tests.
