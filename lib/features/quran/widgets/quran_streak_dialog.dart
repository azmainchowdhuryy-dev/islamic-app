import 'package:material_ui/material_ui.dart';
import 'package:islamic_app/shared/widgets/noori_text.dart';

import '../../../core/localization/bn_digits.dart';

/// A reader-route celebration. At a milestone, the same card also confirms
/// today's reading, so the reader never has to dismiss two dialogs.
class QuranStreakDialog extends StatelessWidget {
  const QuranStreakDialog({
    super.key,
    required this.streak,
    required this.isMilestone,
    required this.bengali,
  });

  final int streak;
  final bool isMilestone;
  final bool bengali;

  @override
  Widget build(BuildContext context) {
    final artwork = isMilestone ? _milestones[streak] : null;
    final accent = artwork?.accent ?? const Color(0xFFA8E7C4);
    final title =
        artwork == null
            ? (streak == 1
                ? (bengali
                    ? 'তোমার স্ট্রিক শুরু হলো!'
                    : 'Your streak starts today!')
                : (bengali
                    ? 'আজকের স্ট্রিক যোগ হয়েছে!'
                    : 'Today counts toward your streak!'))
            : (bengali ? artwork.titleBn : artwork.titleEn);
    final numeral = localizeDigits(streak, bengali ? 'bn' : 'en');
    final duration =
        streak == 365 && artwork != null
            ? (bengali ? '১ বছর' : '1 year')
            : (bengali
                ? '$numeral দিন'
                : '$numeral ${streak == 1 ? 'day' : 'days'}');
    final caption =
        artwork == null
            ? (bengali
                ? 'একদিনে একবারই স্ট্রিক যোগ হয়।'
                : 'Each day can count once toward your reading streak.')
            : (bengali ? artwork.captionBn : artwork.captionEn);

    return Dialog(
      key: const Key('quran_streak_dialog'),
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      backgroundColor: const Color(0xFF0B2F25),
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(26),
        side: BorderSide(color: accent.withValues(alpha: .60)),
      ),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 410),
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  image: const DecorationImage(
                    image: AssetImage('assets/images/noor_emerald_mosque.webp'),
                    fit: BoxFit.cover,
                    alignment: Alignment.centerRight,
                    colorFilter: ColorFilter.mode(
                      Color(0x780B2F25),
                      BlendMode.srcOver,
                    ),
                  ),
                  gradient: LinearGradient(
                    colors: [
                      const Color(0xFF0B2F25),
                      accent.withValues(alpha: .16),
                    ],
                  ),
                ),
                child: SizedBox(
                  width: double.infinity,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 17, 16, 14),
                    child: Column(
                      children: [
                        NooriText(
                          artwork == null
                              ? (bengali
                                  ? 'কুরআন পাঠের স্ট্রিক'
                                  : 'QURAN READING STREAK')
                              : (bengali
                                  ? 'অভিনন্দন · নতুন মাইলস্টোন'
                                  : 'CONGRATULATIONS · MILESTONE'),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: accent,
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 12),
                        DecoratedBox(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: accent, width: 1.2),
                            color: const Color(0xE6134334),
                            boxShadow: [
                              BoxShadow(
                                color: accent.withValues(alpha: .30),
                                blurRadius: 22,
                              ),
                            ],
                          ),
                          child: SizedBox.square(
                            dimension: 65,
                            child: Icon(
                              artwork?.icon ?? Icons.menu_book_rounded,
                              key: const Key('quran_streak_badge'),
                              size: 31,
                              color: accent,
                            ),
                          ),
                        ),
                        const SizedBox(height: 9),
                        NooriText(
                          duration,
                          key: const Key('quran_streak_duration'),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: accent,
                            fontSize: 36,
                            height: 1.18,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        NooriText(
                          bengali
                              ? 'টানা কুরআন পাঠ'
                              : 'of Quran reading in a row',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Color(0xFFE1F0E7),
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 13, 16, 0),
                child: Column(
                  children: [
                    NooriText(
                      title,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Color(0xFFFFF6DC),
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 6),
                    NooriText(
                      caption,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Color(0xFFD7E8DB),
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 13),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        color: const Color(0xFF144838),
                        borderRadius: BorderRadius.circular(13),
                        border: Border.all(
                          color: accent.withValues(alpha: .31),
                        ),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.check_circle_rounded,
                              size: 19,
                              color: accent,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: NooriText(
                                bengali
                                    ? 'আজ ১০টি আলাদা আয়াত পড়া হয়েছে।'
                                    : 'You read 10 distinct ayahs today.',
                                key: const Key(
                                  'quran_streak_daily_confirmation',
                                ),
                                style: const TextStyle(
                                  color: Color(0xFFE8F5E8),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        key: const Key('quran_streak_continue'),
                        style: FilledButton.styleFrom(
                          backgroundColor: accent,
                          foregroundColor: const Color(0xFF092C21),
                          minimumSize: const Size(0, 48),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        onPressed: () => Navigator.of(context).pop(),
                        child: NooriText(
                          bengali ? 'পড়া চালিয়ে যান' : 'Continue reading',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

typedef _Milestone =
    ({
      Color accent,
      IconData icon,
      String titleBn,
      String titleEn,
      String captionBn,
      String captionEn,
    });

const _milestones = <int, _Milestone>{
  7: (
    accent: Color(0xFFF8D984),
    icon: Icons.nights_stay_rounded,
    titleBn: 'এক সপ্তাহের সুন্দর শুরু',
    titleEn: 'A beautiful first week',
    captionBn: 'সাত দিন ধরে কুরআনের জন্য সময় রেখেছ।',
    captionEn: 'You made time for the Quran for seven days straight.',
  ),
  30: (
    accent: Color(0xFFA4E8CC),
    icon: Icons.calendar_month_rounded,
    titleBn: '৩০ দিনের নিয়মিত পাঠ',
    titleEn: 'Thirty days of reading',
    captionBn: 'প্রতিদিনের ছোট চেষ্টায় তৈরি হয়েছে ৩০ দিনের অভ্যাস।',
    captionEn: 'Small daily steps have grown into a 30-day reading habit.',
  ),
  50: (
    accent: Color(0xFFE2C4FF),
    icon: Icons.auto_stories_rounded,
    titleBn: '৫০ দিন, একটানা পাঠ',
    titleEn: 'Fifty days in a row',
    captionBn: 'কুরআন পাঠকে প্রতিদিনের জীবনে জায়গা দিয়েছ।',
    captionEn: 'You have made Quran reading part of your daily routine.',
  ),
  100: (
    accent: Color(0xFFFFC8A3),
    icon: Icons.emoji_events_rounded,
    titleBn: 'কুরআন পাঠের শতদিন',
    titleEn: 'A hundred days with the Quran',
    captionBn: 'একদিন করে এগিয়ে আজ শতদিন পূর্ণ করলে।',
    captionEn: 'One day at a time, you reached a hundred days.',
  ),
  150: (
    accent: Color(0xFFB5DAFF),
    icon: Icons.workspace_premium_rounded,
    titleBn: '১৫০ দিনের মাইলস্টোন',
    titleEn: 'A 150-day milestone',
    captionBn: 'ব্যস্ত দিনের মধ্যেও নিয়মিত পাঠ ধরে রেখেছ।',
    captionEn: 'You kept reading, even on busy days.',
  ),
  200: (
    accent: Color(0xFFF9BFD5),
    icon: Icons.diamond_rounded,
    titleBn: '২০০ দিনের ধারাবাহিকতা',
    titleEn: 'Two hundred days strong',
    captionBn: 'দুই শত দিন ধরে প্রতিদিন কুরআনের কাছে ফিরেছ।',
    captionEn: 'For two hundred days, you returned to the Quran each day.',
  ),
  300: (
    accent: Color(0xFFE4EAAB),
    icon: Icons.auto_awesome_rounded,
    titleBn: '৩০০ দিনের সাধনা',
    titleEn: 'Three hundred days of practice',
    captionBn: 'এক বছরের মাইলস্টোন আর বেশি দূরে নয়।',
    captionEn: 'Your one-year milestone is now in sight.',
  ),
  365: (
    accent: Color(0xFFFFE1AD),
    icon: Icons.military_tech_rounded,
    titleBn: 'কুরআনের সঙ্গে এক বছর',
    titleEn: 'A year with the Quran',
    captionBn:
        'টানা ৩৬৫ দিন। আল্লাহ পাঠ কবুল করুন এবং এই অভ্যাস ধরে রাখার তাওফিক দিন।',
    captionEn:
        '365 days in a row. May Allah accept your reading and help you carry on.',
  ),
};
