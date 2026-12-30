import '../../shared/widgets/noori_text.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/localization/bn_digits.dart';
import '../../shared/widgets/noor_emerald_style.dart';
import 'sins_content.dart';

const _icons = <String, IconData>{
  'shirk': Icons.mosque_outlined,
  'major': Icons.warning_amber_rounded,
  'minor': Icons.balance_rounded,
  'speech': Icons.forum_outlined,
  'rights': Icons.handshake_outlined,
  'repent': Icons.volunteer_activism_outlined,
};

class SinsGuideScreen extends StatelessWidget {
  const SinsGuideScreen({super.key, required this.bengali});
  final bool bengali;

  @override
  Widget build(BuildContext context) {
    final bn = bengali;
    final title = bn ? 'গুনাহসমূহ' : 'Guide to sins';
    return Scaffold(
      key: const Key('sins_guide_dashboard'),
      backgroundColor: noorEmerald,
      appBar: noorAppBar(title: title),
      body: SafeArea(
        top: false,
        child: ListView(
          key: const Key('sins_guide_scroll'),
          padding: const EdgeInsets.fromLTRB(13, 12, 13, 24),
          children: [
            _GuideBanner(
              icon: Icons.auto_stories_outlined,
              title: title,
              subtitle:
                  bn
                      ? 'কুরআন ও হাদিসের আলোকে বিষয়ভিত্তিক গাইড'
                      : 'Explore topics with Quran and Hadith references',
              eyebrow: bn ? 'ইসলামী জ্ঞান' : 'ISLAMIC KNOWLEDGE',
            ),
            const SizedBox(height: 11),
            _GuideFrame(
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 8,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(4, 4, 4, 3),
                      child: UiCaption(
                        bn ? 'বিষয়ভিত্তিক ফোল্ডার' : 'Topic folders',
                        style: const TextStyle(
                          color: noorGold,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    for (final folder in sinFolders)
                      _FolderTile(folder: folder, bn: bn),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 11),
            _GuideFrame(
              child: Padding(
                padding: const EdgeInsets.all(13),
                child: Text(
                  bn
                      ? 'এটি নির্বাচিত বিষয়ের প্রাথমিক গাইড, সব গুনাহের পূর্ণ তালিকা বা ব্যক্তিগত ফতোয়া নয়। একই বিষয় একাধিক বিভাগের সঙ্গে সম্পর্কিত হতে পারে।'
                      : 'This is an introductory guide to selected topics, not an exhaustive list or a personal fatwa. A topic may overlap several categories.',
                  style: const TextStyle(color: noorIvory, height: 1.5),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FolderTile extends StatelessWidget {
  const _FolderTile({required this.folder, required this.bn});
  final SinFolder folder;
  final bool bn;

  @override
  Widget build(BuildContext context) {
    final count = localizeDigits(folder.topics.length, bn ? 'bn' : 'en');
    return Material(
      color: const Color(0xFF0E4234),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.all(Radius.circular(14)),
        side: BorderSide(color: Color(0x99C6AB64)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: Key('sins_folder_${folder.id}'),
        onTap:
            () => Navigator.of(context).push<void>(
              MaterialPageRoute<void>(
                builder: (_) => _FolderScreen(folder: folder, bn: bn),
              ),
            ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 12),
          child: Row(
            children: [
              _IconBadge(icon: _icons[folder.id]!),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    UiCaption(
                      bn ? folder.bn : folder.en,
                      style: const TextStyle(
                        color: noorIvory,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 3),
                    UiCaption(
                      bn ? folder.summaryBn : folder.summaryEn,
                      style: const TextStyle(
                        color: Color(0xFFD4E9DE),
                        fontSize: 12,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 3),
                    UiCaption(
                      bn ? '${count}টি বিষয়' : '$count topics',
                      style: const TextStyle(
                        color: noorGold,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 5),
              const Icon(Icons.chevron_right_rounded, color: noorGold),
            ],
          ),
        ),
      ),
    );
  }
}

class _FolderScreen extends StatelessWidget {
  const _FolderScreen({required this.folder, required this.bn});
  final SinFolder folder;
  final bool bn;

  Future<void> _openSource(BuildContext context, String url) async {
    try {
      if (await launchUrl(
        Uri.parse(url),
        mode: LaunchMode.externalApplication,
      )) {
        return;
      }
    } catch (_) {
      // Keep the visible citation available when no browser handles the link.
    }
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          bn
              ? 'সূত্রের লিংক খোলা যায়নি।'
              : 'Could not open the reference link.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final title = bn ? folder.bn : folder.en;
    return Scaffold(
      key: Key('sins_detail_${folder.id}'),
      backgroundColor: noorEmerald,
      appBar: noorAppBar(title: title),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(13, 12, 13, 24),
          children: [
            _GuideBanner(
              icon: _icons[folder.id]!,
              title: title,
              subtitle: bn ? folder.summaryBn : folder.summaryEn,
              eyebrow: bn ? 'গুনাহসমূহ' : 'GUIDE TO SINS',
            ),
            for (final (bnTitle, enTitle, bnBody, enBody, sources)
                in folder.topics)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: _GuideFrame(
                  child: Padding(
                    padding: const EdgeInsets.all(13),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          bn ? bnTitle : enTitle,
                          style: const TextStyle(
                            color: noorGold,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          bn ? bnBody : enBody,
                          style: const TextStyle(
                            color: noorIvory,
                            fontSize: 15,
                            height: 1.55,
                          ),
                        ),
                        const SizedBox(height: 9),
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          children: [
                            for (final (label, url) in sources)
                              OutlinedButton(
                                onPressed: () => _openSource(context, url),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: noorGold,
                                  side: const BorderSide(
                                    color: Color(0x99C6AB64),
                                  ),
                                ),
                                child: Text(label.split(' / ')[bn ? 0 : 1]),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _GuideFrame extends StatelessWidget {
  const _GuideFrame({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    decoration: noorPanel(
      radius: 19,
    ).copyWith(border: Border.all(color: const Color(0xFFC5A65D))),
    padding: const EdgeInsets.all(3),
    child: Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: const Color(0x709CB99A)),
      ),
      child: child,
    ),
  );
}

class _IconBadge extends StatelessWidget {
  const _IconBadge({required this.icon});
  final IconData icon;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(9),
    decoration: BoxDecoration(
      color: const Color(0x26FFDA81),
      border: Border.all(color: const Color(0x70FFDA81)),
      borderRadius: BorderRadius.circular(11),
    ),
    child: Icon(icon, color: noorGold, size: 22),
  );
}

class _GuideBanner extends StatelessWidget {
  const _GuideBanner({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.eyebrow,
  });
  final IconData icon;
  final String title, subtitle, eyebrow;

  @override
  Widget build(BuildContext context) => _GuideFrame(
    child: ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: Stack(
        children: [
          const Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                image: DecorationImage(
                  image: AssetImage('assets/images/noor_emerald_mosque.webp'),
                  fit: BoxFit.cover,
                  alignment: Alignment.centerRight,
                ),
              ),
            ),
          ),
          const Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Color(0xFF08372A),
                    Color(0xEC08372A),
                    Color(0x6608372A),
                  ],
                  stops: [0, .57, 1],
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(13),
            child: Row(
              children: [
                _IconBadge(icon: icon),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      UiCaption(
                        eyebrow,
                        style: const TextStyle(
                          color: noorGold,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      UiCaption(
                        title,
                        style: const TextStyle(
                          color: noorIvory,
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 4),
                      UiCaption(
                        subtitle,
                        style: const TextStyle(color: noorIvory, height: 1.4),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
