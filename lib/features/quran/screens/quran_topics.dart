part of 'short_surahs_screen.dart';

// Internal preview only. The topical associations and reading notes have not
// received scholarly sign-off. Do not enable the flag in store workflows.
const topicsPreview = bool.fromEnvironment(
  'NOORI_TOPICS_REVIEW',
  defaultValue: !kReleaseMode,
);
String topicsTitle(BuildContext c) =>
    trN(c, 'বিষয়ভিত্তিক', 'By topic', 'विषय', 'موضوعات', 'الموضوعات');
const readingTopics = [
  (
    'দুশ্চিন্তা ও মানসিক প্রশান্তি',
    'Worry and peace',
    'আল্লাহর স্মরণ ও অন্তরের প্রশান্তি।',
    'Remembrance and the heart at rest.',
    ['13:28', '94:5', '94:6'],
    ['21:87'],
  ),
  (
    'রিজিক ও বরকত',
    'Provision',
    'তাকওয়া, ভরসা ও অপ্রত্যাশিত রিজিক।',
    'Mindfulness, trust and unexpected provision.',
    ['65:2', '65:3'],
    ['28:24'],
  ),
  (
    'বাবা-মা',
    'Parents',
    'বাবা-মায়ের প্রতি সদাচরণ ও তাঁদের জন্য দোয়া।',
    'Kindness and prayer for parents.',
    ['17:23'],
    ['17:24', '14:41'],
  ),
  (
    'সন্তান ও পরিবার',
    'Children and family',
    'নিজের ও সন্তানের নামাজের জন্য প্রার্থনা।',
    'Praying for steadfastness in prayer in the family.',
    ['20:132'],
    ['14:40', '25:74'],
  ),
  (
    'অসুস্থতা',
    'Illness',
    'আইয়ুব (আ.) কষ্টের সময় তাঁর রবকে ডেকেছিলেন।',
    'Ayyub called on his Lord in hardship.',
    ['26:80', '21:84'],
    ['21:83'],
  ),
  (
    'বিপদ থেকে আশ্রয়',
    'Protection',
    'অনিষ্ট থেকে আল্লাহর আশ্রয় চাওয়া।',
    'Seeking refuge from harm.',
    ['113:1', '113:2', '113:3', '113:4', '113:5'],
    ['23:97', '23:98'],
  ),
  (
    'ক্ষমা ও তওবা',
    'Forgiveness',
    'আল্লাহর রহমতের আশা ও ভুল স্বীকার।',
    'Hope in mercy and acknowledging mistakes.',
    ['39:53', '39:54'],
    ['7:23'],
  ),
  (
    'ধৈর্য',
    'Patience',
    'ধৈর্য ও নামাজের মাধ্যমে সাহায্য চাওয়া।',
    'Seeking help through patience and prayer.',
    ['2:153', '2:155', '2:156'],
    ['2:250'],
  ),
  (
    'স্বামী-স্ত্রীর সম্পর্ক',
    'Marriage',
    'দাম্পত্যে ভালোবাসা ও দয়া।',
    'Affection and mercy between spouses.',
    ['30:21', '4:19'],
    ['25:74'],
  ),
  (
    'কৃতজ্ঞতা',
    'Gratitude',
    'নেয়ামতের কথা মনে রাখা ও কৃতজ্ঞতার দোয়া।',
    'Remembering blessings and asking to be thankful.',
    ['14:7'],
    ['27:19'],
  ),
  (
    'আখিরাত',
    'Hereafter',
    'দুনিয়া ও আখিরাতের কল্যাণ চাওয়া।',
    'Asking for good in both lives.',
    ['3:185'],
    ['2:201'],
  ),
  (
    'জান্নাত',
    'Paradise',
    'জান্নাতের বর্ণনা ও সেখানে ঘরের জন্য দোয়া।',
    'Description of Paradise and a prayer for a home there.',
    ['47:15', '76:12'],
    ['66:11'],
  ),
  (
    'ভ্রমণ',
    'Travel',
    'বাহনে আরোহণের সময় আল্লাহর অনুগ্রহ স্মরণ।',
    'Remembering blessings when mounting a ride.',
    ['43:12'],
    ['43:13', '43:14'],
  ),
  (
    'ঋণ ও আর্থিক সংকট',
    'Debt and hardship',
    'অসচ্ছল ঋণগ্রহীতাকে সময় দেওয়া ও ঋণ লিখে রাখা।',
    'Giving a debtor more time and documenting loans.',
    ['2:280', '2:282'],
    ['28:24'],
  ),
];

class QuranTopics extends StatelessWidget {
  const QuranTopics({super.key});
  @override
  Widget build(BuildContext c) => Scaffold(
    appBar: AppBar(title: NooriText(topicsTitle(c))),
    body: ListView(
      padding: const EdgeInsets.all(12),
      children: [
        NooriText(
          trN(
            c,
            'পর্যালোচনার খসড়া। বিষয় নির্বাচন ও পাঠের নোট আলেমের যাচাইয়ের অপেক্ষায়।',
            'Review draft. Topic selection and notes await scholarly review.',
          ),
        ),
        for (final (bn, en, note, summary, refs, duas) in readingTopics)
          Card(
            child: ExpansionTile(
              title: NooriText(trN(c, bn, en)),
              children: [
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: NooriText(trN(c, note, summary)),
                ),
                for (final ref in [...refs, ...duas])
                  ListTile(
                    leading: Icon(
                      duas.contains(ref)
                          ? Icons.volunteer_activism_outlined
                          : Icons.menu_book_outlined,
                    ),
                    title: NooriText(
                      '${duas.contains(ref) ? trN(c, "দোয়া", "Supplication") : trN(c, "আয়াত", "Verse")} · $ref',
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () {
                      final (s, a) = parseAyahSearch(ref)!;
                      openAyahN(c, s, a);
                    },
                  ),
                if (en == 'Debt and hardship' || en == 'Worry and peace')
                  const _DebtPrayer(),
              ],
            ),
          ),
      ],
    ),
  );
}

class _DebtPrayer extends StatelessWidget {
  const _DebtPrayer();
  @override
  Widget build(BuildContext c) => FutureBuilder<String>(
    future: rootBundle.loadString('assets/data/dua.json'),
    builder: (c, s) {
      if (!s.hasData) return const SizedBox.shrink();
      final prayer = (jsonDecode(s.data!) as List).firstWhere(
        (v) => v['id'] == 'morning-bukhari-6369',
      );
      return Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            NooriText(
              prayer['arabic_text'],
              textDirection: TextDirection.rtl,
              style: const TextStyle(fontSize: 23, height: 1.8),
            ),
            NooriText(
              trN(
                c,
                prayer['bangla_translation'],
                prayer['english_translation'] ?? prayer['bangla_translation'],
              ),
            ),
            TextButton(
              onPressed: () => reportN(c, 'Sahih al-Bukhari 6369'),
              child: NooriText('Sahih al-Bukhari 6369 · ${reportLabel(c)}'),
            ),
          ],
        ),
      );
    },
  );
}
