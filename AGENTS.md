# The Brief: RSS-only edition

Maintain a compact Flutter RSS/Atom reader for Android and small screens.

- Fetch only explicitly configured HTTPS RSS/Atom endpoints and their robots policies.
- Never add article webpage extraction, HTML news-listing scraping, or a generic publisher proxy.
- Reject redirects to unconfigured URLs. Respect robots policies and rate limits.
- Render publisher-supplied feed text; open article links in the external browser.
- Do not automatically load embedded feed images, frames, or other external media.
- Keep publisher content rights separate from the software's MIT license.
- Retain the three Amsterdam editions, finite lists, local bookmarks, and offline feed cache.
- Keep the RSS cache namespace separate from older reader-mode data.
- Format changed Dart files, run flutter analyze and flutter test, and retain Android release internet permission.
- Never commit secrets, signing material, build output, or runtime data.
- Obtain user authorization for external publication and destructive actions.
