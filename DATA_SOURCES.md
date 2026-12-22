# Hadithi data sources

Hadithi's new collection payloads are generated from the pinned release
[Jaguar16/open-hadith-data v1.1.0](https://github.com/Jaguar16/open-hadith-data/releases/tag/v1.1.0).

- Arabic hadith texts and structured data: upstream declares CC0 1.0 / public domain.
- English translations: sourced from sunnah.com and may have separate redistribution restrictions; the app uses Arabic text only.
- Upstream warns that the extracted dataset may be incomplete or contain errors. Verify against authenticated editions and qualified scholarship.
- Musnad Ahmad in this upstream release contains only 1,374 hadiths across 8 books; it must not be presented as the complete Musnad.

The app downloads one collection JSON at a time. Sahih al-Bukhari and Sahih Muslim are intended to be bundled as app assets; other collections are optional downloads.
