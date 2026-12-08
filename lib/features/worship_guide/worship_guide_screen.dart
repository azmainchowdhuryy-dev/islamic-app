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
    const entries = [WorshipGuide.prayer, WorshipGuide.wudu];
    return Container(
      key: const Key('home_worship_guides'),
      decoration: noorPanel(radius: 19),
      padding: const EdgeInsets.all(13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            bn ? 'নামাজ ও ওজু শিখুন' : 'Learn prayer and wudu',
            style: const TextStyle(
              color: noorGold,
              fontWeight: FontWeight.w800,
              fontSize: 17,
            ),
          ),
          const SizedBox(height: 6),
          for (final guide in entries)
            ListTile(
              key: Key('open_worship_guide_${guide.name}'),
              contentPadding: const EdgeInsets.symmetric(horizontal: 5),
              leading: Icon(switch (guide) {
                WorshipGuide.prayer => Icons.mosque_outlined,
                WorshipGuide.wudu => Icons.water_drop_outlined,
                WorshipGuide.fastingVirtues => Icons.nightlight_outlined,
                WorshipGuide.fastingBreakers => Icons.info_outline,
              }, color: noorGold),
              title: Text(
                guide.title(bn),
                style: const TextStyle(
                  color: noorIvory,
                  fontWeight: FontWeight.w700,
                ),
              ),
              trailing: const Icon(Icons.chevron_right, color: noorGold),
              onTap:
                  () => Navigator.of(context).push<void>(
                    MaterialPageRoute<void>(
                      builder:
                          (_) => WorshipGuideScreen(
                            guide: guide,
                            language: language,
                          ),
                    ),
                  ),
            ),
        ],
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
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(15),
          side: const BorderSide(color: Color(0x5DDFC378)),
        ),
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

    return Container(
      key: const Key('ramadan_fast_guides'),
      decoration: noorPanel(radius: 20, selected: true),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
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
              fontSize: 21,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            bn ? 'কুরআন ও হাদিসের সূত্রসহ' : 'With Quran and Hadith references',
            style: const TextStyle(color: Color(0xFFDAEAD9), fontSize: 12),
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, box) {
              final cards = [
                card(
                  WorshipGuide.fastingVirtues,
                  Icons.nightlight_outlined,
                  bn ? 'তাকওয়া, সওয়াব ও রোজার উদ্দেশ্য' : 'Purpose and reward',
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
