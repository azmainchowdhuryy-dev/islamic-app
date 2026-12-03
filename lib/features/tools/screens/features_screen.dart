import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/app_strings.dart';
import '../../../core/theme/app_colors.dart';
import '../../hadith/screens/hadith_dua_screen.dart';
import '../../settings/screens/ibadah_tools_screen.dart';
import '../../quran/screens/short_surahs_screen.dart';
import '../../tasbih/screens/tasbih_screen.dart';
import 'ruqyah_screen.dart';

class FeaturesScreen extends ConsumerWidget {
  const FeaturesScreen({super.key});

  void _open(BuildContext context, Widget page) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => page),
    );
  }

  Widget _sectionTitle(BuildContext context, String title) => Padding(
        padding: const EdgeInsets.only(top: 18, bottom: 10),
        child: Text(
          title,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
      );

  Widget _featureCard({
    required BuildContext context,
    required IconData icon,
    required String title,
    required String description,
    required VoidCallback onTap,
    Color? color,
  }) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final badgeBackground =
        isDark ? AppColors.iconBadge : scheme.primaryContainer;
    final tint = color ??
        (isDark ? AppColors.primaryAccent : scheme.onPrimaryContainer);
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: badgeBackground,
                child: Icon(icon, color: tint),
              ),
              const SizedBox(height: 12),
              Text(
                title,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
              ),
              const SizedBox(height: 4),
              Text(
                description,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = ref.watch(stringsProvider);
    final bn = strings.lang == 'bn';
    final featureCardAspectRatio =
        MediaQuery.of(context).size.width < 360 ? 0.9 : 1.25;

    return Scaffold(
      appBar: AppBar(title: Text(bn ? 'সব ফিচার' : 'All Features')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        children: [
          Builder(
            builder: (context) {
              final theme = Theme.of(context);
              final scheme = theme.colorScheme;
              final isDark = theme.brightness == Brightness.dark;
              final bannerBackground =
                  isDark ? AppColors.heroSurface : scheme.primaryContainer;
              final bannerForeground =
                  isDark ? AppColors.primaryText : scheme.onPrimaryContainer;
              final bannerIconColor =
                  isDark ? AppColors.primaryAccent : scheme.primary;

              return Container(
                key: const Key('features_highlight_banner'),
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: bannerBackground,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: isDark ? AppColors.subtleBorder : scheme.outlineVariant,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.auto_awesome,
                      size: 34,
                      color: bannerIconColor,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        bn
                            ? 'ইবাদত, যিকির ও দৈনন্দিন ইসলামী প্রয়োজনের সব টুল এক জায়গায়'
                            : 'Daily worship, remembrance and Islamic tools in one place',
                        style: theme.textTheme.bodyLarge?.copyWith(
                          color: bannerForeground,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          _sectionTitle(context, bn ? 'ট্র্যাকার' : 'Trackers'),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            childAspectRatio: featureCardAspectRatio,
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            children: [
              _featureCard(
                context: context,
                icon: Icons.mosque_outlined,
                title: bn ? 'আজকের নামাজ' : 'Prayer Tracker',
                description: bn ? 'পাঁচ ওয়াক্তের হিসাব রাখুন' : 'Track your five daily prayers',
                onTap: () => _open(
                  context,
                  const IbadahToolsScreen(section: IbadahToolsSection.prayers),
                ),
              ),
              _featureCard(
                context: context,
                icon: Icons.checklist_rtl,
                title: bn ? 'দৈনিক আমল' : 'Daily Amal',
                description: bn ? 'প্রতিদিনের ভালো কাজের তালিকা' : 'Keep a daily good-deeds checklist',
                onTap: () => _open(
                  context,
                  const IbadahToolsScreen(section: IbadahToolsSection.dailyAmal),
                ),
              ),
            ],
          ),
          _sectionTitle(context, bn ? 'ইসলামী টুলস' : 'Islamic Tools'),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            childAspectRatio: featureCardAspectRatio,
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            children: [
              _featureCard(
                context: context,
                icon: Icons.menu_book_outlined,
                title: bn ? 'রুকইয়াহ' : 'Ruqyah',
                description: bn ? 'কুরআনের আয়াত ও সহিহ সুন্নাহ' : 'Quranic recitations and authentic Sunnah',
                onTap: () => _open(context, const RuqyahScreen()),
              ),
              _featureCard(
                context: context,
                icon: Icons.favorite_outline,
                title: bn ? 'আল্লাহর ৯৯ নাম' : '99 Names of Allah',
                description: bn ? 'আরবি, উচ্চারণ ও অর্থ' : 'Arabic, transliteration and meanings',
                onTap: () => _open(
                  context,
                  const IbadahToolsScreen(section: IbadahToolsSection.names),
                ),
              ),
              _featureCard(
                context: context,
                icon: Icons.fingerprint,
                title: bn ? 'তাসবিহ' : 'Tasbih',
                description: bn ? 'ডিজিটাল যিকির কাউন্টার' : 'Digital dhikr counter',
                onTap: () => _open(context, const TasbihScreen()),
              ),
            ],
          ),
          _sectionTitle(context, bn ? 'জ্ঞান ও দোয়া' : 'Knowledge and Duas'),
          _featureCard(
            context: context,
            icon: Icons.auto_stories_outlined,
            title: bn ? 'আল-কুরআন' : 'Al Quran',
            description: bn ? '১১৪টি সূরা, আরবি পাঠ ও আয়াতভিত্তিক বাংলা অর্থ' : '114 surahs with Arabic text and verse-by-verse Bengali meanings',
            onTap: () => _open(context, const ShortSurahsScreen()),
          ),
          const SizedBox(height: 10),
          _featureCard(
            context: context,
            icon: Icons.menu_book,
            title: bn ? 'হাদিস ও দোয়া' : 'Hadith and Dua',
            description: bn ? 'বিষয়ভিত্তিক হাদিস ও কুরআনের দোয়া' : 'Browse hadith and Quranic duas by topic',
            onTap: () => _open(context, const HadithDuaScreen()),
          ),
        ],
      ),
    );
  }
}
