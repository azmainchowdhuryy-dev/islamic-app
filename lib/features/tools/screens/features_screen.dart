import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:islamic_app/shared/widgets/noori_text.dart';

import '../../../core/localization/app_strings.dart';
import '../../../shared/widgets/noor_emerald_style.dart';
import '../../hadith/screens/hadith_dua_screen.dart';
import '../../quran/screens/short_surahs_screen.dart';
import '../../settings/screens/ibadah_tools_screen.dart';
import '../../tasbih/screens/tasbih_screen.dart';
import '../../sins_guide/sins_guide_screen.dart';
import 'ruqyah_screen.dart';

typedef _Feature =
    ({IconData icon, String title, String description, Widget page});

class FeaturesScreen extends ConsumerWidget {
  const FeaturesScreen({super.key});

  Widget _featureCard(
    BuildContext context,
    _Feature feature,
    Color accent,
    bool dark,
  ) {
    final border = BorderRadius.circular(18);
    final foreground = dark ? noorIvory : const Color(0xFF153B2E);
    return Semantics(
      button: true,
      child: Material(
        color: dark ? const Color(0xFF104333) : const Color(0xFFFCFFFA),
        shape: RoundedRectangleBorder(
          borderRadius: border,
          side: BorderSide(color: accent.withValues(alpha: dark ? .42 : .32)),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap:
              () => Navigator.of(context).push<void>(
                MaterialPageRoute<void>(builder: (_) => feature.page),
              ),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      width: 39,
                      height: 39,
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: .14),
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: Icon(feature.icon, color: accent, size: 23),
                    ),
                    Container(
                      width: 27,
                      height: 27,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: accent.withValues(alpha: .31),
                        ),
                        color: accent.withValues(alpha: .08),
                      ),
                      child: Icon(
                        Icons.arrow_forward_rounded,
                        color: accent,
                        size: 15,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 9),
                NooriText(
                  feature.title,
                  style: TextStyle(
                    color: foreground,
                    fontSize: 16,
                    height: 1.25,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                NooriText(
                  feature.description,
                  style: TextStyle(
                    color: foreground.withValues(alpha: .83),
                    fontSize: 13,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _group(
    BuildContext context, {
    required String title,
    required String number,
    required String count,
    required Color accent,
    required List<_Feature> features,
    required bool dark,
  }) => Container(
    margin: const EdgeInsets.only(top: 14),
    padding: const EdgeInsets.all(9),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: accent.withValues(alpha: .42)),
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors:
            dark
                ? [
                  Color.alphaBlend(accent.withValues(alpha: .10), noorEmerald),
                  const Color(0xFF092E25),
                ]
                : [
                  Color.alphaBlend(accent.withValues(alpha: .08), Colors.white),
                  const Color(0xFFFAFDFA),
                ],
      ),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            ExcludeSemantics(
              child: Container(
                alignment: Alignment.center,
                constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
                padding: const EdgeInsets.symmetric(horizontal: 5),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: .12),
                  borderRadius: BorderRadius.circular(9),
                ),
                child: NooriText(
                  number,
                  style: TextStyle(
                    color: accent,
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Semantics(
                header: true,
                child: NooriText(
                  title,
                  style: TextStyle(
                    color: accent,
                    fontSize: 17,
                    height: 1.28,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 6),
            NooriText(
              count,
              style: TextStyle(
                color: accent,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        LayoutBuilder(
          builder: (context, constraints) {
            final twoColumns =
                constraints.maxWidth >= 305 &&
                MediaQuery.textScalerOf(context).scale(16) <= 21;
            if (!twoColumns) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 8,
                children: [
                  for (final feature in features)
                    _featureCard(context, feature, accent, dark),
                ],
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 8,
              children: [
                for (int i = 0; i < features.length; i += 2)
                  if (i == features.length - 1)
                    _featureCard(context, features[i], accent, dark)
                  else
                    IntrinsicHeight(
                      child: Row(
                        spacing: 8,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (final feature in features.skip(i).take(2))
                            Expanded(
                              child: _featureCard(
                                context,
                                feature,
                                accent,
                                dark,
                              ),
                            ),
                        ],
                      ),
                    ),
              ],
            );
          },
        ),
      ],
    ),
  );

  Widget _heroStat(IconData icon, String text) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
    decoration: BoxDecoration(
      color: const Color(0xC0104A37),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: const Color(0x72FFDA81)),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, color: noorGold, size: 13),
        const SizedBox(width: 5),
        Flexible(
          child: NooriText(
            text,
            style: const TextStyle(
              color: noorIvory,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bn = ref.watch(stringsProvider).lang == 'bn';
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      key: const Key('all_features_dashboard'),
      backgroundColor: dark ? noorEmerald : const Color(0xFFEAF4ED),
      appBar: AppBar(
        backgroundColor: dark ? noorEmerald : const Color(0xFFEAF4ED),
        foregroundColor: dark ? noorGold : const Color(0xFF153B2E),
        surfaceTintColor: Colors.transparent,
        title: NooriText(
          bn ? 'সব ফিচার' : 'All Features',
          style: const TextStyle(fontWeight: FontWeight.w900),
        ),
        leading:
            Navigator.of(context).canPop()
                ? BackButton(
                  key: const Key('all_features_back'),
                  onPressed: () => Navigator.of(context).pop(),
                )
                : null,
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          key: const Key('all_features_scroll'),
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 24),
          children: [
            Container(
              key: const Key('features_highlight_banner'),
              decoration: noorPanel(radius: 22, selected: true),
              clipBehavior: Clip.antiAlias,
              child: Stack(
                children: [
                  const Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        image: DecorationImage(
                          image: AssetImage(
                            'assets/images/noor_emerald_mosque.webp',
                          ),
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
                            Color(0xEB08372A),
                            Color(0x5508372A),
                          ],
                          stops: [0, .53, 1],
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(15, 14, 15, 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.auto_awesome_rounded,
                              color: noorGold,
                              size: 15,
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: NooriText(
                                bn ? 'নূরী টুলকিট' : 'NOORI TOOLKIT',
                                style: const TextStyle(
                                  color: noorGold,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        NooriText(
                          bn ? 'ইবাদতের সঙ্গী' : 'Your worship companion',
                          style: const TextStyle(
                            color: noorGold,
                            fontSize: 23,
                            height: 1.24,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 4),
                        NooriText(
                          bn
                              ? 'নামাজ, কুরআন ও যিকির এক জায়গায়'
                              : 'Prayer, Quran and dhikr in one place',
                          style: const TextStyle(
                            color: noorIvory,
                            fontSize: 13,
                            height: 1.35,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 7,
                          runSpacing: 6,
                          children: [
                            _heroStat(
                              Icons.grid_view_rounded,
                              bn ? '৮টি ফিচার' : '8 tools',
                            ),
                            _heroStat(
                              Icons.layers_outlined,
                              bn ? '৩টি বিভাগ' : '3 sections',
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            _group(
              context,
              title: bn ? 'ট্র্যাকার' : 'Trackers',
              number: bn ? '০১' : '01',
              count: bn ? '২টি' : '2 tools',
              accent: dark ? noorGold : const Color(0xFF795112),
              dark: dark,
              features: [
                (
                  icon: Icons.mosque_outlined,
                  title: bn ? 'আজকের নামাজ' : 'Prayer Tracker',
                  description:
                      bn
                          ? 'পাঁচ ওয়াক্তের হিসাব'
                          : 'Track the five daily prayers',
                  page: const IbadahToolsScreen(
                    section: IbadahToolsSection.prayers,
                  ),
                ),
                (
                  icon: Icons.checklist_rounded,
                  title: bn ? 'দৈনিক আমল' : 'Daily Amal',
                  description:
                      bn
                          ? 'ভালো কাজের চেকলিস্ট'
                          : 'Your daily good-deeds checklist',
                  page: const IbadahToolsScreen(
                    section: IbadahToolsSection.dailyAmal,
                  ),
                ),
              ],
            ),
            _group(
              context,
              title: bn ? 'ইসলামী টুলস' : 'Islamic Tools',
              number: bn ? '০২' : '02',
              count: bn ? '৩টি' : '3 tools',
              accent: dark ? const Color(0xFF9FE6C4) : const Color(0xFF1A674C),
              dark: dark,
              features: [
                (
                  icon: Icons.shield_outlined,
                  title: bn ? 'রুকইয়াহ' : 'Ruqyah',
                  description:
                      bn
                          ? 'কুরআনের আয়াত ও সহিহ সুন্নাহ'
                          : 'Quranic recitations and authentic Sunnah',
                  page: const RuqyahScreen(),
                ),
                (
                  icon: Icons.favorite_outline,
                  title: bn ? 'আল্লাহর ৯৯ নাম' : '99 Names of Allah',
                  description:
                      bn
                          ? 'আরবি, উচ্চারণ ও অর্থ'
                          : 'Arabic, transliteration and meanings',
                  page: const IbadahToolsScreen(
                    section: IbadahToolsSection.names,
                  ),
                ),
                (
                  icon: Icons.fingerprint,
                  title: bn ? 'তাসবিহ' : 'Tasbih',
                  description:
                      bn ? 'ডিজিটাল যিকির কাউন্টার' : 'Digital dhikr counter',
                  page: const TasbihScreen(),
                ),
              ],
            ),
            _group(
              context,
              title: bn ? 'জ্ঞান ও দোয়া' : 'Knowledge and Duas',
              number: bn ? '০৩' : '03',
              count: bn ? '৩টি' : '3 tools',
              accent: dark ? const Color(0xFFC5D9FD) : const Color(0xFF334F80),
              dark: dark,
              features: [
                (
                  icon: Icons.auto_stories_outlined,
                  title: bn ? 'আল-কুরআন' : 'Al Quran',
                  description:
                      bn
                          ? '১১৪টি সূরা ও আয়াতের অর্থ'
                          : '114 surahs and verse meanings',
                  page: const ShortSurahsScreen(),
                ),
                (
                  icon: Icons.menu_book_rounded,
                  title: bn ? 'হাদিস ও দোয়া' : 'Hadith and Dua',
                  description:
                      bn
                          ? 'বিষয় অনুযায়ী পড়ুন'
                          : 'Browse hadith and duas by topic',
                  page: const HadithDuaScreen(),
                ),
                (
                  icon: Icons.folder_open_outlined,
                  title: bn ? 'গুনাহসমূহ' : 'Guide to sins',
                  description:
                      bn
                          ? 'শিরক, ছোট-বড় গুনাহ, মানুষের হক ও তওবা'
                          : 'Shirk, major and minor sins, rights and repentance',
                  page: SinsGuideScreen(bengali: bn),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
