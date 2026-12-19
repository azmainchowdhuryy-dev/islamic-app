import 'package:material_ui/material_ui.dart';
import 'package:islamic_app/shared/widgets/noori_text.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../shared/widgets/noor_emerald_style.dart';

typedef _GuideSource = ({String label, String url});

/// A local, bilingual guide to the night prayer. Only source links need internet.
class TahajjudGuideScreen extends StatelessWidget {
  const TahajjudGuideScreen({
    super.key,
    required this.bengali,
    required this.city,
    required this.isha,
    required this.lastThird,
    required this.fajr,
  });

  final bool bengali;
  final String city;
  final String isha;
  final String lastThird;
  final String fajr;

  String _t(String bn, String en) => bengali ? bn : en;

  _GuideSource _source(String bn, String en, String url) => (
    label: _t(bn, en),
    url: url,
  );

  Future<void> _openSource(BuildContext context, String url) async {
    try {
      if (await launchUrl(
        Uri.parse(url),
        mode: LaunchMode.externalApplication,
      )) {
        return;
      }
    } catch (_) {
      // The guide and its reference labels are still available offline.
    }
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: NooriText(
          _t('সূত্রের লিংক খোলা যায়নি।', 'Could not open the source link.'),
        ),
      ),
    );
  }

  Widget _sources(BuildContext context, List<_GuideSource> sources) => Wrap(
    spacing: 5,
    children: [
      for (final source in sources)
        TextButton(
          onPressed: () => _openSource(context, source.url),
          style: TextButton.styleFrom(
            foregroundColor: noorGold,
            minimumSize: const Size(0, 48),
            padding: const EdgeInsets.symmetric(horizontal: 5),
          ),
          child: NooriText(
            source.label,
            style: const TextStyle(
              fontSize: 13,
              decoration: TextDecoration.underline,
              decorationColor: noorGold,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
    ],
  );

  Widget _timingLine(String label, String value, {bool highlight = false}) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Wrap(
          spacing: 12,
          runSpacing: 3,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            NooriText(label, style: const TextStyle(color: noorIvory, fontSize: 14)),
            NooriText(
              value,
              style: TextStyle(
                color: highlight ? noorGold : noorIvory,
                fontSize: highlight ? 18 : 15,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      );

  Widget _timeCard(BuildContext context) => Container(
    key: const Key('tahajjud_night_times'),
    decoration: noorPanel(radius: 23, selected: true),
    clipBehavior: Clip.antiAlias,
    child: Stack(
      children: [
        const Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              image: DecorationImage(
                image: AssetImage('assets/images/noor_prayer_night.webp'),
                alignment: Alignment.centerRight,
                fit: BoxFit.cover,
              ),
            ),
          ),
        ),
        const Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xC6062823), Color(0xFA062823)],
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 15, 16, 9),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Align(
                alignment: AlignmentDirectional.centerStart,
                child: Icon(
                  Icons.nights_stay_rounded,
                  color: noorGold,
                  size: 26,
                ),
              ),
              const SizedBox(height: 6),
              NooriText(
                _t('রাতের সালাতের সময়', 'Night prayer window'),
                style: const TextStyle(
                  color: noorGold,
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                ),
              ),
              NooriText(city, style: const TextStyle(color: noorIvory)),
              const SizedBox(height: 8),
              _timingLine(_t('ইশার ওয়াক্ত শুরু', 'Isha begins'), isha),
              _timingLine(
                _t('শেষ এক-তৃতীয়াংশ শুরু', 'Last third starts'),
                lastThird,
                highlight: true,
              ),
              _timingLine(
                _t('ফজর শুরু হলে শেষ', 'Ends at the start of Fajr'),
                fajr,
              ),
              const SizedBox(height: 6),
              NooriText(
                _t(
                  'ইশার সালাতের পর থেকে ফজরের আগে রাতের সালাত পড়ুন। মাগরিব থেকে ফজর পর্যন্ত সময় ধরে শেষ তৃতীয়াংশ হিসাব করা হয়।',
                  'Pray at night after Isha and before Fajr. The final third is calculated from Maghrib to Fajr.',
                ),
                style: const TextStyle(color: noorIvory, height: 1.45),
              ),
              _sources(context, [
                _source(
                  'সহিহ বুখারি ১১৪৫',
                  'Sahih al-Bukhari 1145',
                  'https://sunnah.com/bukhari:1145',
                ),
              ]),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _card(
    BuildContext context, {
    required Key key,
    required IconData icon,
    required String title,
    required List<String> paragraphs,
    required List<_GuideSource> sources,
    String? arabic,
  }) => Container(
    key: key,
    decoration: noorPanel(radius: 19),
    padding: const EdgeInsets.fromLTRB(15, 13, 15, 5),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Icon(icon, color: noorGold),
            const SizedBox(width: 8),
            Expanded(
              child: Semantics(
                header: true,
                child: NooriText(
                  title,
                  style: const TextStyle(
                    color: noorGold,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ),
          ],
        ),
        for (final paragraph in paragraphs)
          Padding(
            padding: const EdgeInsets.only(top: 7),
            child: NooriText(
              paragraph,
              style: const TextStyle(
                color: noorIvory,
                fontSize: 14,
                height: 1.52,
              ),
            ),
          ),
        if (arabic != null)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Directionality(
              textDirection: TextDirection.rtl,
              child: SelectableText(
                arabic,
                style: const TextStyle(
                  color: noorGold,
                  fontSize: 21,
                  height: 1.8,
                ),
              ),
            ),
          ),
        _sources(context, sources),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    key: const Key('tahajjud_guide_screen'),
    backgroundColor: noorEmerald,
    appBar: noorMasthead(title: _t('তাহাজ্জুদ', 'Tahajjud')),
    body: SafeArea(
      top: false,
      child: ListView(
        key: const Key('tahajjud_guide_scroll'),
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 22),
        children: [
          _timeCard(context),
          const SizedBox(height: 10),
          _card(
            context,
            key: const Key('tahajjud_virtue'),
            icon: Icons.auto_stories_outlined,
            title: _t('কেন গুরুত্বপূর্ণ', 'Why it matters'),
            paragraphs: [
              _t(
                'আল্লাহ সূরা আল-ইসরায় নবী ﷺ-কে রাতে অতিরিক্ত সালাত আদায়ের নির্দেশ দিয়েছেন। রাসুল ﷺ বলেছেন, ফরজ সালাতের পর সবচেয়ে উত্তম সালাত হলো রাতের সালাত।',
                'In Al-Isra, Allah directs the Prophet ﷺ to offer additional prayer at night. The Prophet ﷺ taught that night prayer is the best prayer after the obligatory prayers.',
              ),
            ],
            sources: [
              _source(
                'আল-ইসরা ১৭:৭৯',
                'Al-Isra 17:79',
                'https://quran.com/17/79',
              ),
              _source(
                'সহিহ মুসলিম ১১৬৩a',
                'Sahih Muslim 1163a',
                'https://sunnah.com/muslim:1163a',
              ),
            ],
          ),
          const SizedBox(height: 10),
          _card(
            context,
            key: const Key('tahajjud_steps'),
            icon: Icons.checklist_rounded,
            title: _t('কীভাবে পড়বেন', 'How to pray'),
            paragraphs: [
              _t(
                '• শুরুতে দুই রাকাত হালকা করে পড়ুন। আরও পড়তে চাইলে দুই রাকাত করে সালাম দিন। ফজর শুরু হওয়ার আগেই রাতের সালাত শেষ করুন।',
                '• Begin with two short rak‘ahs. If you pray more, pray in pairs, ending each pair with salam. Finish night prayer before Fajr begins.',
              ),
              _t(
                '• শেষ রাতে উঠতে পারবেন বলে আশা থাকলে রাতের শেষে বিতর পড়ুন। উঠতে না পারার আশঙ্কা থাকলে আগেই বিতর পড়ে নিন।',
                '• If you expect to wake later, leave Witr until the end of the night. If you fear you may not wake, pray Witr earlier.',
              ),
            ],
            sources: [
              _source(
                'সহিহ মুসলিম ৭৬৮',
                'Sahih Muslim 768',
                'https://sunnah.com/muslim:768',
              ),
              _source(
                'সহিহ বুখারি ৯৯০',
                'Sahih al-Bukhari 990',
                'https://sunnah.com/bukhari:990',
              ),
              _source(
                'সহিহ মুসলিম ৭৫৫a',
                'Sahih Muslim 755a',
                'https://sunnah.com/muslim:755a',
              ),
            ],
          ),
          const SizedBox(height: 10),
          _card(
            context,
            key: const Key('tahajjud_dua'),
            icon: Icons.volunteer_activism_outlined,
            title: _t('দোয়া ও ইস্তিগফার', 'Dua and seeking forgiveness'),
            paragraphs: [
              _t(
                'শেষ রাতে আল্লাহর কাছে ক্ষমা ও নিজের প্রয়োজন চাইতে পারেন। দুনিয়া ও আখিরাতের কল্যাণ চাওয়ার একটি কুরআনি দোয়া নিচে দেওয়া হলো। এটি তাহাজ্জুদের জন্য নির্ধারিত কোনো দোয়া নয়।',
                'Ask Allah for forgiveness and for what you need in the last part of the night. Below is a Quranic dua for good in this life and the next. It is not prescribed specifically for Tahajjud.',
              ),
              _t(
                'অর্থ: হে আমাদের রব, দুনিয়া ও আখিরাতে আমাদের কল্যাণ দিন এবং আগুনের শাস্তি থেকে রক্ষা করুন।',
                'Meaning: Our Lord, grant us good in this world and the Hereafter, and protect us from the punishment of the Fire.',
              ),
            ],
            arabic:
                'رَبَّنَا آتِنَا فِي الدُّنْيَا حَسَنَةً وَفِي الْآخِرَةِ حَسَنَةً وَقِنَا عَذَابَ النَّارِ',
            sources: [
              _source(
                'আয-যারিয়াত ৫১:১৮',
                'Adh-Dhariyat 51:18',
                'https://quran.com/51/18',
              ),
              _source(
                'আল-বাকারা ২:২০১',
                'Al-Baqarah 2:201',
                'https://quran.com/2/201',
              ),
            ],
          ),
        ],
      ),
    ),
  );
}
