part of 'short_surahs_screen.dart';

class QuranSources extends StatelessWidget {
  const QuranSources();

  Future<void> _openSource(BuildContext context, String url) async {
    final uri = Uri.parse(url);
    try {
      if (await launchUrl(uri, mode: LaunchMode.externalApplication)) return;
    } catch (_) {}
    if (context.mounted)
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: SelectableText(url)));
  }

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodyMedium?.copyWith(
      color: Theme.of(context).colorScheme.onSurface,
      height: 1.6,
    );
    final linkStyle = Theme.of(context).textTheme.bodyMedium?.copyWith(
      color: Theme.of(context).colorScheme.primary,
      decoration: TextDecoration.underline,
    );
    return Scaffold(
      appBar: AppBar(title: NooriText(_label(context, 'Sources'))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
        children: [
          for (final l in translationSources.keys)
            ActionN(
              Icons.menu_book,
              translationCredit(l),
              () => _openSource(
                context,
                'https://quranenc.com/en/browse/${translationSources[l]!.$1}',
              ),
            ),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  NooriText(
                    'Bundled Arabic Quran Text',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  NooriText(
                    'Tanzil Quran Text (Uthmani, Version 1.1), Tanzil Project. '
                    'অ্যাপে থাকা তানযিলের আরবি পাঠ অপরিবর্তিত রাখা হয়েছে। '
                    'অ্যাপে থাকা ২৬টি সূরার আরবি তানযিল থেকে। বাকি সূরার আরবি QuranEnc.com থেকে।',
                    style: style,
                  ),
                  const SizedBox(height: 8),
                  InkWell(
                    onTap: () => _openSource(context, 'https://tanzil.net'),
                    child: NooriText('https://tanzil.net', style: linkStyle),
                  ),
                  const SizedBox(height: 18),
                  NooriText(
                    'Bengali Translation & Notes',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  NooriText(
                    'ড. আবূ বকর মুহাম্মাদ যাকারিয়া, QuranEnc.com, সংস্করণ 1.1.1। '
                    'অনুবাদ ও টীকা অপরিবর্তিত রাখা হয়েছে।',
                    style: style,
                  ),
                  const SizedBox(height: 8),
                  InkWell(
                    onTap:
                        () => _openSource(
                          context,
                          'https://quranenc.com/bn/browse/bengali_zakaria',
                        ),
                    child: NooriText(
                      'https://quranenc.com/bn/browse/bengali_zakaria',
                      style: linkStyle,
                    ),
                  ),
                  const SizedBox(height: 18),
                  NooriText(
                    'English Translation',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  NooriText(
                    'Saheeh International, published by Noor International Center, QuranEnc.com, version 1.1.2. Translation and full notes are preserved. Collapsed notes may show a short excerpt.',
                    style: style,
                  ),
                  const SizedBox(height: 8),
                  InkWell(
                    onTap:
                        () => _openSource(
                          context,
                          'https://quranenc.com/en/browse/english_saheeh',
                        ),
                    child: NooriText(
                      'https://quranenc.com/en/browse/english_saheeh',
                      style: linkStyle,
                    ),
                  ),
                  const SizedBox(height: 18),
                  InkWell(
                    onTap:
                        () => _openSource(
                          context,
                          'https://tanzil.net/docs/quran_metadata',
                        ),
                    child: NooriText(
                      'Juz and Madina page index: Tanzil Quran Metadata (CC BY)',
                      style: linkStyle,
                    ),
                  ),
                  const SizedBox(height: 18),
                  NooriText(
                    'Full-surah Audio',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  NooriText(
                    'Mishary Rashid Alafasy · Mahmoud Khalil Al-Husary\nMP3Quran.net · EveryAyah.com · Quran Foundation',
                    style: style,
                  ),
                  const SizedBox(height: 8),
                  InkWell(
                    onTap:
                        () => _openSource(context, 'https://www.mp3quran.net/'),
                    child: NooriText(
                      'https://www.mp3quran.net/',
                      style: linkStyle,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  NooriText(
                    'Required Tanzil Copyright & License Notice',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 12),
                  const SelectableText(
                    'Tanzil Quran Text (Uthmani, Version 1.1)\n'
                    'Copyright (C) 2007-2021 Tanzil Project\n'
                    'License: Creative Commons Attribution 3.0\n\n'
                    'This copy of the Quran text is carefully produced, highly '
                    'verified and continuously monitored by a group of specialists '
                    'in Tanzil Project.\n\n'
                    'TERMS OF USE:\n'
                    '- Permission is granted to copy and distribute verbatim copies '
                    'of this text, but CHANGING IT IS NOT ALLOWED.\n'
                    '- This Quran text can be used in any website or application, '
                    'provided that its source (Tanzil Project) is clearly indicated, '
                    'and a link is made to tanzil.net to enable users to keep track '
                    'of changes.\n'
                    '- This copyright notice shall be included in all verbatim '
                    'copies of the text, and shall be reproduced appropriately in '
                    'all files derived from or containing substantial portion of '
                    'this text.\n'
                    'Please check updates at: http://tanzil.net/updates/',
                    style: TextStyle(height: 1.6),
                  ),
                  const SizedBox(height: 8),
                  InkWell(
                    onTap:
                        () => _openSource(
                          context,
                          'https://tanzil.net/docs/Text_License',
                        ),
                    child: NooriText(
                      'License page: https://tanzil.net/docs/Text_License',
                      style: linkStyle,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  NooriText(
                    'Translation Usage Information',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  NooriText(
                    'QuranEnc-এর প্রকাশিত অনুবাদ ও টীকা তাদের নির্ধারিত শর্ত অনুযায়ী '
                    'উৎস ও সংস্করণ উল্লেখ করে ব্যবহার করা হয়েছে।',
                    style: style,
                  ),
                  const SizedBox(height: 8),
                  InkWell(
                    onTap: () => _openSource(context, 'https://quranenc.com/'),
                    child: NooriText('QuranEnc.com', style: linkStyle),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Decorative cover illustration only, independent of the reading position.
