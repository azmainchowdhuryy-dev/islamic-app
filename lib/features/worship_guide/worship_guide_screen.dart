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
    final entries =
        ramadan
            ? [WorshipGuide.fastingVirtues, WorshipGuide.fastingBreakers]
            : [WorshipGuide.prayer, WorshipGuide.wudu];
    return Container(
      key: Key(ramadan ? 'ramadan_fast_guides' : 'home_worship_guides'),
      decoration: noorPanel(radius: 19),
      padding: const EdgeInsets.all(13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            ramadan
                ? (bn ? 'রোজা সম্পর্কে জানুন' : 'Learn about fasting')
                : (bn ? 'নামাজ ও ওজু শিখুন' : 'Learn prayer and wudu'),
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
