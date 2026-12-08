import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../shared/widgets/noor_emerald_style.dart';
import 'guide_content.dart';

class NoorWorshipGuideCards extends StatelessWidget {
  const NoorWorshipGuideCards({
    super.key,
    required this.language,
    this.ramadan = false,
  });
  final String language;
  final bool ramadan;
  @override
  Widget build(BuildContext context) {
    final bn = language == 'bn';
    if (ramadan) return _FastingGuideDashboard(language: language);
    return _GuideFrame(
      key: const Key('home_worship_guides'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DecoratedBox(
            decoration: const BoxDecoration(
              image: DecorationImage(
                image: AssetImage('assets/images/noor_emerald_mosque.webp'),
                fit: BoxFit.cover,
                alignment: Alignment.centerRight,
              ),
            ),
            child: DecoratedBox(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Color(0xFF07392D),
                    Color(0xF207392D),
                    Color(0x6007392D),
                  ],
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(15, 13, 15, 14),
                child: Row(
                  children: [
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: const Color(0x26FFDA81),
                        borderRadius: BorderRadius.circular(13),
                        border: Border.all(color: const Color(0x70FFDA81)),
                      ),
                      child: const Padding(
                        padding: EdgeInsets.all(9),
                        child: Icon(
                          Icons.mosque_outlined,
                          color: noorGold,
                          size: 24,
                        ),
                      ),
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            bn ? 'নামাজ ও ওজু শিখুন' : 'Learn prayer and wudu',
                            style: const TextStyle(
                              color: noorGold,
                              fontWeight: FontWeight.w800,
                              fontSize: 19,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            bn
                                ? 'কুরআন ও হাদিসের সূত্রসহ'
                                : 'With Quran and Hadith references',
                            style: const TextStyle(
                              color: noorIvory,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(11),
            child: Column(
              children: [
                _PrayerGuideTile(
                  guide: WorshipGuide.prayer,
                  language: language,
                  icon: Icons.menu_book_rounded,
                  subtitle:
                      bn
                          ? 'গুরুত্ব, পড়ার নিয়ম, নামাজ ছুটলে করণীয় ও ভঙ্গের কারণ'
                          : 'Why it matters, how to pray, missed prayers and what invalidates prayer',
                ),
                const SizedBox(height: 7),
                _PrayerGuideTile(
                  guide: WorshipGuide.wudu,
                  language: language,
                  icon: Icons.water_drop_outlined,
                  subtitle:
                      bn
                          ? 'ওজুর ধাপ ও সাধারণ ভুল'
                          : 'Step-by-step wudu and common mistakes',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

const _guideOutlineSoft = Color(0x669CB99A);
const _guideOutlineGold = Color(0xFFC5A65D);
const _guideTileOutline = RoundedRectangleBorder(
  side: BorderSide(color: Color(0x88C5A65D)),
  borderRadius: BorderRadius.all(Radius.circular(13)),
);

class _GuideFrame extends StatelessWidget {
  const _GuideFrame({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: noorPanel(
        radius: 21,
      ).copyWith(border: Border.all(color: _guideOutlineGold, width: 1.2)),
      padding: const EdgeInsets.all(3),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(17),
          border: Border.all(color: _guideOutlineSoft),
        ),
        clipBehavior: Clip.antiAlias,
        child: child,
      ),
    );
  }
}

class _PrayerGuideTile extends StatelessWidget {
  const _PrayerGuideTile({
    required this.guide,
    required this.language,
    required this.icon,
    required this.subtitle,
  });

  final WorshipGuide guide;
  final String language;
  final IconData icon;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFF0B4335),
      shape: _guideTileOutline,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: Key('open_worship_guide_${guide.name}'),
        onTap:
            () => Navigator.of(context).push<void>(
              MaterialPageRoute<void>(
                builder:
                    (_) => WorshipGuideScreen(guide: guide, language: language),
              ),
            ),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 11),
          child: Row(
            children: [
              Icon(icon, color: noorGold, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      guide.title(language == 'bn'),
                      style: const TextStyle(
                        color: noorIvory,
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        color: Color(0xFFDCEEE6),
                        fontSize: 12,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              const Icon(Icons.chevron_right, color: noorGold, size: 19),
            ],
          ),
        ),
      ),
    );
  }
}

class _FastingGuideDashboard extends StatelessWidget {
  const _FastingGuideDashboard({required this.language});
  final String language;

  @override
  Widget build(BuildContext context) {
    final bn = language == 'bn';
    Widget card(
      WorshipGuide guide,
      IconData icon,
      String subtitle,
      Color color,
    ) {
      return Material(
        color: color,
        shape: _guideTileOutline,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: Key('open_worship_guide_${guide.name}'),
          onTap:
              () => Navigator.of(context).push<void>(
                MaterialPageRoute<void>(
                  builder:
                      (_) =>
                          WorshipGuideScreen(guide: guide, language: language),
                ),
              ),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: const Color(0x29F2CE79),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(7),
                        child: Icon(icon, color: noorGold, size: 20),
                      ),
                    ),
                    const Icon(Icons.north_east, color: noorGold, size: 17),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  guide.title(bn),
                  style: const TextStyle(
                    color: noorIvory,
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: Color(0xFFDAEAD9),
                    fontSize: 12,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return _GuideFrame(
      key: const Key('ramadan_fast_guides'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DecoratedBox(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF183D2F), Color(0xFF285141)],
              ),
              border: Border(bottom: BorderSide(color: _guideOutlineSoft)),
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(15, 12, 15, 13),
              child: Row(
                children: [
                  const Icon(
                    Icons.nightlight_outlined,
                    color: noorGold,
                    size: 27,
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          bn ? 'রমজানের গাইড' : 'Ramadan guide',
                          style: const TextStyle(
                            color: noorGold,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          bn ? 'রোজা সম্পর্কে জানুন' : 'Learn about fasting',
                          style: const TextStyle(
                            color: noorIvory,
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          bn
                              ? 'কুরআন ও হাদিসের সূত্রসহ'
                              : 'With Quran and Hadith references',
                          style: const TextStyle(
                            color: Color(0xFFDAEAD9),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(11),
            child: LayoutBuilder(
              builder: (context, box) {
                final cards = [
                  card(
                    WorshipGuide.fastingVirtues,
                    Icons.nightlight_outlined,
                    bn
                        ? 'তাকওয়া, সওয়াব ও রোজার উদ্দেশ্য'
                        : 'Purpose and reward',
                    const Color(0xFF245542),
                  ),
                  card(
                    WorshipGuide.fastingBreakers,
                    Icons.rule_rounded,
                    bn
                        ? 'কীসে ভাঙে, কীসে ভাঙে না'
                        : 'What does and does not break it',
                    const Color(0xFF124538),
                  ),
                ];
                if (box.maxWidth < 260 ||
                    MediaQuery.textScalerOf(context).scale(14) > 19) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      cards.first,
                      const SizedBox(height: 8),
                      cards.last,
                    ],
                  );
                }
                return IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(child: cards.first),
                      const SizedBox(width: 8),
                      Expanded(child: cards.last),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class WorshipGuideScreen extends StatelessWidget {
  const WorshipGuideScreen({
    super.key,
    required this.guide,
    required this.language,
  });
  final WorshipGuide guide;
  final String language;

  Future<void> _source(BuildContext context, String url, bool bn) async {
    try {
      if (await launchUrl(
        Uri.parse(url),
        mode: LaunchMode.externalApplication,
      )) {
        return;
      }
    } catch (_) {
      // A copied citation remains usable when the browser cannot open.
    }
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          bn ? 'সূত্রটি খোলা যায়নি।' : 'Could not open the reference.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bn = language == 'bn';
    return Scaffold(
      key: Key('worship_guide_${guide.name}'),
      backgroundColor: noorEmerald,
      appBar: noorAppBar(title: guide.title(bn)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(13, 11, 13, 24),
          children: [
            for (final (titleBn, titleEn, textBn, textEn, sources)
                in guide.entries)
              Container(
                decoration: noorPanel(radius: 18),
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(15),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      bn ? titleBn : titleEn,
                      style: const TextStyle(
                        color: noorGold,
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      bn ? textBn : textEn,
                      style: const TextStyle(
                        color: noorIvory,
                        fontSize: 15,
                        height: 1.55,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Wrap(
                      spacing: 4,
                      children: [
                        for (final (label, url) in sources)
                          TextButton(
                            style: TextButton.styleFrom(
                              foregroundColor: noorGold,
                            ),
                            onPressed: () => _source(context, url, bn),
                            child: Text(label.split(' / ')[bn ? 0 : 1]),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            Text(
              bn
                  ? 'এটি প্রাথমিক গাইড। বিস্তারিত মাসআলায় মাজহাবভেদে পার্থক্য থাকতে পারে।'
                  : 'This is a beginner’s guide. Some detailed rulings differ among schools of law.',
              style: const TextStyle(color: Color(0xFFC0D8CB), height: 1.5),
            ),
          ],
        ),
      ),
    );
  }
}
