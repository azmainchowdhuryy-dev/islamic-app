import 'package:material_ui/material_ui.dart';
import 'package:islamic_app/shared/widgets/noori_text.dart';

import '../../../shared/widgets/noor_emerald_style.dart';

enum MoreUtility { settings, notifications, help, donate }

extension MoreUtilityLabel on MoreUtility {
  IconData get icon => switch (this) {
    MoreUtility.settings => Icons.tune_rounded,
    MoreUtility.notifications => Icons.notifications_active_outlined,
    MoreUtility.help => Icons.support_agent_rounded,
    MoreUtility.donate => Icons.volunteer_activism_outlined,
  };

  Color get accent => switch (this) {
    MoreUtility.settings => const Color(0xFFFFDA83),
    MoreUtility.notifications => const Color(0xFF9AE5D3),
    MoreUtility.help => const Color(0xFFBBDBFF),
    MoreUtility.donate => const Color(0xFFF4BDB3),
  };

  String title(bool bn, {String? language}) =>
      language == 'hi'
          ? const ['ऐप सेटिंग्स', 'सूचनाएँ', 'मदद', 'दान करें'][index]
          : language == 'ar'
          ? const ['إعدادات التطبيق', 'الإشعارات', 'المساعدة', 'تبرع'][index]
          : language == 'ur'
          ? switch (this) {
            MoreUtility.settings => 'ایپ کی ترتیبات',
            MoreUtility.notifications => 'اطلاعات',
            MoreUtility.help => 'مدد',
            MoreUtility.donate => 'عطیہ دیں',
          }
          : switch (this) {
            MoreUtility.settings => bn ? 'অ্যাপ সেটিংস' : 'App settings',
            MoreUtility.notifications => bn ? 'নোটিফিকেশন' : 'Notifications',
            MoreUtility.help => bn ? 'সহায়তা' : 'Help',
            MoreUtility.donate => bn ? 'দান করুন' : 'Donate',
          };

  String subtitle(bool bn, {String? language}) =>
      language == 'hi'
          ? const ['ऐप सेटिंग्स', 'सूचनाएँ', 'मदद', 'दान करें'][index]
          : language == 'ar'
          ? const ['إعدادات التطبيق', 'الإشعارات', 'المساعدة', 'تبرع'][index]
          : language == 'ur'
          ? switch (this) {
            MoreUtility.settings => 'زبان، تھیم اور ضلع',
            MoreUtility.notifications => 'نماز اور اذکار کی یاد دہانی',
            MoreUtility.help => 'رابطہ اور رازداری',
            MoreUtility.donate => 'عطیہ دینے کے طریقے',
          }
          : switch (this) {
            MoreUtility.settings =>
              bn ? 'ভাষা, থিম ও জেলা' : 'Language, theme and district',
            MoreUtility.notifications =>
              bn ? 'নামাজ ও আমলের স্মরণিকা' : 'Prayer and adhkar reminders',
            MoreUtility.help =>
              bn ? 'যোগাযোগ ও গোপনীয়তা' : 'Contact and privacy',
            MoreUtility.donate => bn ? 'অনুদানের মাধ্যম' : 'Donation methods',
          };
}

BoxDecoration _utilityPanel(BuildContext context, double radius) {
  final theme = Theme.of(context);
  if (theme.brightness == Brightness.dark) {
    return noorPanel(radius: radius, selected: true);
  }
  final colors = theme.colorScheme;
  return BoxDecoration(
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(color: colors.outlineVariant),
    gradient: LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [colors.surface, colors.surfaceContainerLow],
    ),
  );
}

class MoreUtilityDashboard extends StatelessWidget {
  const MoreUtilityDashboard({
    super.key,
    required this.bengali,
    required this.onOpen,
  });

  final bool bengali;
  final ValueChanged<MoreUtility> onOpen;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: _utilityPanel(context, 22),
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          NooriText(
            bengali ? 'সেটিংস ও সহায়তা' : 'Settings & support',
            style: TextStyle(
              color:
                  Theme.of(context).brightness == Brightness.dark
                      ? noorGold
                      : Theme.of(context).colorScheme.primary,
              fontSize: 19,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 10),
          LayoutBuilder(
            builder: (context, limits) {
              final tiles = [
                for (final entry in MoreUtility.values)
                  _UtilityTile(
                    key: Key('more_${entry.name}'),
                    entry: entry,
                    bengali: bengali,
                    onTap: () => onOpen(entry),
                  ),
              ];
              if (limits.maxWidth < 270 ||
                  MediaQuery.textScalerOf(context).scale(14) > 20) {
                return Column(
                  spacing: 8,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: tiles,
                );
              }
              return Column(
                spacing: 8,
                children: [
                  for (var i = 0; i < tiles.length; i += 2)
                    IntrinsicHeight(
                      child: Row(
                        spacing: 8,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(child: tiles[i]),
                          Expanded(child: tiles[i + 1]),
                        ],
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    ),
  );
}

class _UtilityTile extends StatelessWidget {
  const _UtilityTile({
    super.key,
    required this.entry,
    required this.bengali,
    required this.onTap,
  });

  final MoreUtility entry;
  final bool bengali;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(14);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final accent =
        dark
            ? entry.accent
            : switch (entry) {
              MoreUtility.settings => const Color(0xFF72500E),
              MoreUtility.notifications => const Color(0xFF126450),
              MoreUtility.help => const Color(0xFF265886),
              MoreUtility.donate => const Color(0xFF8D4745),
            };
    return Material(
      color: dark ? noorEmerald : colors.surface,
      borderRadius: radius,
      child: Ink(
        decoration: BoxDecoration(
          borderRadius: radius,
          border: Border.all(color: accent.withValues(alpha: .34)),
          gradient: LinearGradient(
            colors: [
              accent.withValues(alpha: dark ? .14 : .07),
              dark ? const Color(0xFF0A3128) : colors.surface,
            ],
          ),
        ),
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(entry.icon, color: accent, size: 22),
                    const Spacer(),
                    Icon(Icons.arrow_forward_rounded, color: accent, size: 15),
                  ],
                ),
                const SizedBox(height: 6),
                NooriText(
                  entry.title(
                    bengali,
                    language: Localizations.localeOf(context).languageCode,
                  ),
                  style: TextStyle(
                    color: dark ? noorIvory : colors.onSurface,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                NooriText(
                  entry.subtitle(
                    bengali,
                    language: Localizations.localeOf(context).languageCode,
                  ),
                  style: TextStyle(
                    color:
                        dark
                            ? const Color(0xFFCFDDD1)
                            : colors.onSurfaceVariant,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class MoreUtilityPage extends StatelessWidget {
  const MoreUtilityPage({
    super.key,
    required this.entry,
    required this.bengali,
    required this.sections,
  });

  final MoreUtility entry;
  final bool bengali;
  final List<Widget> sections;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: dark ? noorEmerald : theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: dark ? noorEmerald : theme.colorScheme.surface,
        foregroundColor: dark ? noorIvory : theme.colorScheme.onSurface,
        surfaceTintColor: Colors.transparent,
        leading: BackButton(key: const Key('more_utility_back')),
        title: NooriText(
          entry.title(
            bengali,
            language: Localizations.localeOf(context).languageCode,
          ),
        ),
      ),
      body: ListView(
        key: Key('more_utility_${entry.name}'),
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 24),
        children: [
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: entry.accent.withValues(alpha: .58)),
              image: const DecorationImage(
                image: AssetImage('assets/images/noor_emerald_mosque.webp'),
                fit: BoxFit.cover,
                alignment: Alignment.centerRight,
                colorFilter: ColorFilter.mode(
                  Color(0x8A062E23),
                  BlendMode.srcOver,
                ),
              ),
            ),
            padding: const EdgeInsets.all(17),
            child: Row(
              children: [
                Icon(entry.icon, color: entry.accent, size: 29),
                const SizedBox(width: 12),
                Expanded(
                  child: NooriText(
                    entry.subtitle(
                      bengali,
                      language: Localizations.localeOf(context).languageCode,
                    ),
                    style: const TextStyle(
                      color: noorIvory,
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),
          for (final section in sections) ...[
            const SizedBox(height: 12),
            DecoratedBox(
              decoration: _utilityPanel(context, 17),
              child: Padding(padding: const EdgeInsets.all(4), child: section),
            ),
          ],
        ],
      ),
    );
  }
}
