# Offline reader data

The packages ending at chapters 3, 6 and 10 were rebuilt on 20 December 2026 from the QuranEnc chapter API. For each chapter 1 through 10 the two responses used were
- https://quranenc.com/api/v1/translation/sura/bengali_zakaria/1 (Dr. Abu Bakr Muhammad Zakaria)
- https://quranenc.com/api/v1/translation/sura/english_saheeh/1 (Saheeh International, Noor International Center)

Replace the final path segment with the chapter number. The Arabic text was identical in both responses. Preserve the Arabic, published translations and notes without editorial changes. Verify the chapter, verse and global IDs in both responses. These files follow the same schema as the packages for chapters 11 through 114. The separate short-chapter catalog continues to use the Tanzil Uthmani edition and its existing copyright notice. The index is derived from Tanzil metadata.

Run flutter test test/quran_all_offline_test.dart and python3 tool/check_noori_package.py before building. Run the latter again with APK or AAB paths after packaging. Review changes to publisher data independently before updating the digest manifest. A structural test cannot replace scholarly review.

## Optional reader locales

The Hindi and Urdu files were packaged on 21 December 2026 from the complete QuranEnc.com SQLite publications. Each row retains the translation and the publisher's footnotes without edits. The reader loads one or more matching chapters by surah number, then selects by ayah number. Search normalization applies only to comparisons.

| Edition | Version | SQLite SHA256 |
| --- | --- | --- |
| [Azizul Haq Al-Omari](https://quranenc.com/downloads/sqlite/hindi_omari.zip) | 1.1.5 | 9f5208ae22da5b6af4a9be95438cf5f35e0e195a91f217aa26b336f58efed31b |
| [Muhammad Ibrahim Junagarhi](https://quranenc.com/downloads/sqlite/urdu_junagarhi.zip) | 1.1.3 | 20ccc96bd25e481ca248e8a02d354a316bda2b6fc325fd2aeb5cdd26f7fb11bb |

Before publishing check the [QuranEnc translation list](https://quranenc.com/en/home/api/) for updates and forward any correction to the publisher. Keep every note and attribution. The 14-topic reading index is available in release builds as requested by the owner. All 44 distinct verse references were checked against the bundled Quran text and Bengali translations; the index opens the original reader. The short subject descriptions are not independent tafsir or claims of scholarly approval. The topic selection still awaits qualified scholarly review, as disclosed on the screen. The additional supplication is sourced to https://sunnah.com/bukhari:6369. Do not add prescriptive claims, guaranteed outcomes, or unsourced religious rulings.
