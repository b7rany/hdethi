# Hadithi data sources

Hadithi's new collection payloads are generated from the pinned release
[Jaguar16/open-hadith-data v1.1.0](https://github.com/Jaguar16/open-hadith-data/releases/tag/v1.1.0).

- Arabic hadith texts and structured data: upstream declares CC0 1.0 / public domain.
- English translations: sourced from sunnah.com and may have separate redistribution restrictions; the app uses Arabic text only.
- Upstream warns that the extracted dataset may be incomplete or contain errors. Verify against authenticated editions and qualified scholarship.
- Musnad Ahmad in this upstream release contains only 1,374 hadiths across 8 books; it must not be presented as the complete Musnad.

The standard Arabic JSON edition for all 17 collections is bundled in the APK for first-run offline reading and search. An optional expanded/vocalized edition is generated from the checked-in Open-Hadith-Data CSV files for nine collections (Bukhari, Muslim, Abu Dawud, Tirmidhi, Nasai, Ibn Majah, Muwatta Malik, Musnad Ahmad, and Darimi). Those expanded files are downloaded separately and retained locally. The expanded edition is not advertised for the remaining eight collections until a verifiable source is available.

The expanded CSVs retain the upstream text and, where present, the accompanying explanation column. Their source declares the Open Database License (ODbL 1.0) for the database and Database Contents License (DbCL 1.0) for individual contents; the source license text is preserved in `LICENSE-Open-Hadith-Data`. The expanded dataset is a separate extraction, so its record counts and numbering can differ from the standard JSON edition.
