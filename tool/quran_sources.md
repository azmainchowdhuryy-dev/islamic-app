# Offline reader data

The packages ending at chapters 3, 6 and 10 were rebuilt on 20 December 2026 from the QuranEnc chapter API. For each chapter 1 through 10 the two responses used were
- https://quranenc.com/api/v1/translation/sura/bengali_zakaria/1 (Dr. Abu Bakr Muhammad Zakaria)
- https://quranenc.com/api/v1/translation/sura/english_saheeh/1 (Saheeh International, Noor International Center)

Replace the final path segment with the chapter number. The Arabic text was identical in both responses. Preserve the Arabic, published translations and notes without editorial changes. Verify the chapter, verse and global IDs in both responses. These files follow the same schema as the packages for chapters 11 through 114. The separate short-chapter catalog continues to use the Tanzil Uthmani edition and its existing copyright notice. The index is derived from Tanzil metadata.

Run flutter test test/quran_all_offline_test.dart and python3 tool/check_noori_package.py before building. Run the latter again with APK or AAB paths after packaging. Review changes to publisher data independently before updating the digest manifest. A structural test cannot replace scholarly review.
