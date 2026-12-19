import 'package:material_ui/material_ui.dart';
import 'package:islamic_app/shared/widgets/noori_text.dart';

import '../../../core/localization/app_strings.dart';
import '../../../shared/widgets/noor_emerald_style.dart';

enum IbadahTrackerKind { prayers, dailyAmal }

class IbadahTrackerDashboard extends StatelessWidget {
  const IbadahTrackerDashboard({
    super.key,
    required this.kind,
    required this.screenTitle,
    required this.strings,
    required this.date,
    required this.items,
    required this.completed,
    required this.onToggle,
    this.additionalPrayers = const [],
    this.additionalCompleted = const {},
    this.onToggleAdditional,
  });

  final IbadahTrackerKind kind;
  final String screenTitle;
  final AppStrings strings;
  final DateTime date;
  final List<(String, String, String)> items;
  final Set<String> completed;
  final ValueChanged<String> onToggle;
  final List<(String, String, String)> additionalPrayers;
  final Set<String> additionalCompleted;
  final ValueChanged<String>? onToggleAdditional;

  bool get _prayers => kind == IbadahTrackerKind.prayers;
  bool get _bn => strings.lang == 'bn';

  static const _icons = {
    'fajr': Icons.wb_twilight_rounded,
    'dhuhr': Icons.wb_sunny_rounded,
    'asr': Icons.wb_sunny_outlined,
    'maghrib': Icons.wb_twilight_outlined,
    'isha': Icons.nightlight_round,
    'tahajjud': Icons.bedtime_outlined,
    'duha': Icons.wb_sunny_outlined,
    'witr': Icons.dark_mode_outlined,
    'quran': Icons.menu_book_rounded,
    'morning': Icons.sunny,
    'evening': Icons.nightlight_round,
    'charity': Icons.volunteer_activism_outlined,
    'parents': Icons.favorite_rounded,
    'istighfar': Icons.self_improvement_rounded,
  };

  static const _amalColors = {
    'quran': Color(0xFFF4D07E),
    'morning': Color(0xFFF4BC77),
    'evening': Color(0xFFB9CCE8),
    'charity': Color(0xFF9ADBBC),
    'parents': Color(0xFFF0BEB0),
    'istighfar': Color(0xFFC7C2EE),
  };

  String _dateLabel() {
    const bn = [
      'জানুয়ারি',
      'ফেব্রুয়ারি',
      'মার্চ',
      'এপ্রিল',
      'মে',
      'জুন',
      'জুলাই',
      'আগস্ট',
      'সেপ্টেম্বর',
      'অক্টোবর',
      'নভেম্বর',
      'ডিসেম্বর',
    ];
    const en = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    return '${strings.digits(date.day)} ${(_bn ? bn : en)[date.month - 1]}, ${strings.digits(date.year)}';
  }

  @override
  Widget build(BuildContext context) {
    final subtitle =
        _prayers
            ? (_bn ? 'পাঁচ ওয়াক্ত নামাজের হিসাব' : 'Daily Prayer Tracker')
            : (_bn ? 'আজকের আমলের তালিকা' : 'Today’s Amal Checklist');
    final checkedCount =
        items.where((item) => completed.contains(item.$1)).length;
    final remaining = items.length - checkedCount;
    final scopeKey = _prayers ? 'prayer' : 'amal';
    final intro =
        _prayers
            ? (_bn
                ? 'এটি ব্যক্তিগত হিসাব, নামাজের সময়সূচি নয়।'
                : 'This is a personal log, not a prayer timetable.')
            : (_bn
                ? 'প্রতিদিন নতুন তালিকা শুরু হবে।'
                : 'A fresh checklist starts each day.');
    final count =
        '${strings.digits(checkedCount)} / ${strings.digits(items.length)}';
    final progressLabel = _bn ? '$count সম্পন্ন' : '$count completed';

    return Scaffold(
      backgroundColor: noorEmerald,
      appBar: noorMasthead(title: screenTitle),
      body: SafeArea(
        top: false,
        child: ListView(
          key: Key('${scopeKey}_tracker_dashboard'),
          padding: const EdgeInsets.fromLTRB(13, 8, 13, 20),
          children: [
            _TrackerHero(
              key: Key('${scopeKey}_tracker_hero'),
              prayers: _prayers,
              title: subtitle,
              formattedDate: _dateLabel(),
              progressLabel: progressLabel,
              count: count,
              statusLabel:
                  remaining == 0
                      ? (_bn ? 'আজকের সবগুলো সম্পন্ন' : 'Finished for today')
                      : (_bn
                          ? 'বাকি ${strings.digits(remaining)}টি'
                          : '$remaining remaining'),
              done: checkedCount,
              total: items.length,
              prayerSteps:
                  _prayers
                      ? items
                          .map((item) => completed.contains(item.$1))
                          .toList()
                      : null,
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Icon(
                  _prayers ? Icons.schedule_rounded : Icons.checklist_rounded,
                  color: noorGold,
                  size: 22,
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Semantics(
                    header: true,
                    child: NooriText(
                      _prayers
                          ? (_bn
                              ? 'আজকের পাঁচ ওয়াক্ত'
                              : 'Today’s five prayers')
                          : (_bn ? 'আমলের চেকলিস্ট' : 'Amal checklist'),
                      style: const TextStyle(
                        color: noorGold,
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            NooriText(
              _bn
                  ? 'সম্পন্ন হলে সংশ্লিষ্ট কার্ডে ট্যাপ করুন।'
                  : 'Tap an item to mark it complete.',
              style: const TextStyle(color: Color(0xFFD0E4D8), fontSize: 12),
            ),
            const SizedBox(height: 9),
            if (_prayers)
              for (final item in items)
                Padding(
                  padding: const EdgeInsets.only(bottom: 7),
                  child: _TrackerTile(
                    key: Key('prayer_tracker_${item.$1}'),
                    prayers: true,
                    label: _bn ? item.$2 : item.$3,
                    done: completed.contains(item.$1),
                    icon: _icons[item.$1]!,
                    accent: noorGold,
                    doneLabel: _bn ? 'আদায় হয়েছে' : 'Completed',
                    openLabel: _bn ? 'এখনো চিহ্নিত নয়' : 'Not marked',
                    onToggle: () => onToggle(item.$1),
                  ),
                )
            else
              LayoutBuilder(
                builder: (context, constraints) {
                  final oneColumn =
                      constraints.maxWidth < 280 ||
                      MediaQuery.textScalerOf(context).scale(16) > 22;
                  final columns = oneColumn ? 1 : 2;
                  final spacing = 8.0;
                  final width =
                      (constraints.maxWidth - (columns - 1) * spacing) /
                      columns;
                  return Wrap(
                    spacing: spacing,
                    runSpacing: 8,
                    children: [
                      for (final item in items)
                        SizedBox(
                          width: width,
                          child: _TrackerTile(
                            key: Key('daily_amal_tracker_${item.$1}'),
                            prayers: false,
                            label: _bn ? item.$2 : item.$3,
                            done: completed.contains(item.$1),
                            icon: _icons[item.$1]!,
                            accent: _amalColors[item.$1]!,
                            doneLabel: _bn ? 'সম্পন্ন' : 'Completed',
                            openLabel: _bn ? 'এখনো চিহ্নিত নয়' : 'Not marked',
                            onToggle: () => onToggle(item.$1),
                          ),
                        ),
                    ],
                  );
                },
              ),
            if (_prayers &&
                additionalPrayers.isNotEmpty &&
                onToggleAdditional != null) ...[
              const SizedBox(height: 11),
              _additionalPrayerPanel(),
            ],
            const SizedBox(height: 10),
            NooriText(
              intro,
              style: const TextStyle(color: Color(0xFFD0E4D8), fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  Widget _additionalPrayerPanel() {
    final done =
        additionalPrayers
            .where((item) => additionalCompleted.contains(item.$1))
            .length;
    final count =
        '${strings.digits(done)} / ${strings.digits(additionalPrayers.length)}';
    return DecoratedBox(
      key: const Key('additional_prayer_panel'),
      decoration: noorPanel(radius: 20, selected: true),
      child: Padding(
        padding: const EdgeInsets.all(11),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const Icon(Icons.mosque_outlined, color: noorGold, size: 20),
                const SizedBox(width: 7),
                Expanded(
                  child: Semantics(
                    header: true,
                    child: NooriText(
                      _bn ? 'অন্যান্য নামাজ' : 'Other prayers',
                      style: const TextStyle(
                        color: noorGold,
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 5),
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: const Color(0xFF0B372B),
                    borderRadius: BorderRadius.circular(50),
                    border: Border.all(color: const Color(0xA7C7A764)),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    child: NooriText(
                      count,
                      key: const Key('additional_prayer_count'),
                      style: const TextStyle(
                        color: noorGold,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 5),
            NooriText(
              _bn
                  ? 'পাঁচ ওয়াক্তের হিসাব থেকে আলাদা'
                  : 'Logged separately from the five daily prayers',
              style: const TextStyle(color: Color(0xFFD0E4D8), fontSize: 12),
            ),
            const SizedBox(height: 9),
            for (final item in additionalPrayers) ...[
              _TrackerTile(
                key: Key('additional_prayer_tracker_${item.$1}'),
                prayers: true,
                label: _bn ? item.$2 : item.$3,
                done: additionalCompleted.contains(item.$1),
                icon: _icons[item.$1]!,
                accent: const Color(0xFFA2DEBE),
                doneLabel: _bn ? 'আদায় হয়েছে' : 'Completed',
                openLabel: _bn ? 'এখনো চিহ্নিত নয়' : 'Not marked',
                onToggle: () => onToggleAdditional!(item.$1),
              ),
              if (item != additionalPrayers.last) const SizedBox(height: 6),
            ],
          ],
        ),
      ),
    );
  }
}

class _TrackerHero extends StatelessWidget {
  const _TrackerHero({
    super.key,
    required this.prayers,
    required this.title,
    required this.formattedDate,
    required this.progressLabel,
    required this.count,
    required this.statusLabel,
    required this.done,
    required this.total,
    this.prayerSteps,
  });

  final bool prayers;
  final String title, formattedDate, progressLabel, count, statusLabel;
  final int done, total;
  final List<bool>? prayerSteps;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(21),
    child: DecoratedBox(
      decoration: BoxDecoration(
        border: Border.all(color: const Color(0xFF998053)),
        borderRadius: BorderRadius.circular(21),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: Padding(
              padding: const EdgeInsets.all(1),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  image: DecorationImage(
                    image: AssetImage(
                      prayers
                          ? 'assets/images/noor_prayer_dawn.webp'
                          : 'assets/images/noor_emerald_mosque.webp',
                    ),
                    fit: BoxFit.cover,
                    alignment: Alignment.centerRight,
                  ),
                ),
                child: const DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Color(0xFA092F24),
                        Color(0xDE0C392A),
                        Color(0x640A271F),
                      ],
                      stops: [0, .50, 1],
                    ),
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 13, 14, 13),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                NooriText(
                  title,
                  style: const TextStyle(
                    color: noorGold,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(
                      Icons.calendar_today_outlined,
                      color: noorIvory,
                      size: 14,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: NooriText(
                        formattedDate,
                        style: const TextStyle(
                          color: noorIvory,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Semantics(
                  liveRegion: true,
                  label: progressLabel,
                  child: ExcludeSemantics(
                    child: Wrap(
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 9,
                      runSpacing: 3,
                      children: [
                        NooriText(
                          count,
                          style: const TextStyle(
                            color: noorGold,
                            fontSize: 31,
                            fontWeight: FontWeight.w900,
                            height: 1,
                          ),
                        ),
                        DecoratedBox(
                          decoration: BoxDecoration(
                            color: const Color(0xDB0C3227),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: const Color(0xFF718E66)),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 4,
                            ),
                            child: NooriText(
                              statusLabel,
                              style: const TextStyle(
                                color: noorIvory,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 11),
                if (prayerSteps case final steps?)
                  ExcludeSemantics(
                    child: Row(
                      children: [
                        for (var index = 0; index < steps.length; index++) ...[
                          if (index != 0) const SizedBox(width: 3),
                          Expanded(
                            child: Container(
                              height: 6,
                              decoration: BoxDecoration(
                                color:
                                    steps[index]
                                        ? noorGold
                                        : const Color(0xFF497263),
                                borderRadius: BorderRadius.circular(6),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  )
                else
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: LinearProgressIndicator(
                      value: done / total,
                      minHeight: 6,
                      color: noorGold,
                      backgroundColor: const Color(0xFF497263),
                      semanticsLabel: progressLabel,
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

class _TrackerTile extends StatelessWidget {
  const _TrackerTile({
    super.key,
    required this.prayers,
    required this.label,
    required this.done,
    required this.icon,
    required this.accent,
    required this.doneLabel,
    required this.openLabel,
    required this.onToggle,
  });

  final bool prayers, done;
  final String label, doneLabel, openLabel;
  final IconData icon;
  final Color accent;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final iconTile = DecoratedBox(
      decoration: BoxDecoration(
        color: accent.withValues(alpha: .17),
        borderRadius: BorderRadius.circular(prayers ? 12 : 10),
      ),
      child: SizedBox.square(
        dimension: 36,
        child: Icon(icon, color: accent, size: 20),
      ),
    );
    final check = Icon(
      done ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
      color: done ? noorGold : const Color(0xFF91BDAB),
      size: 21,
    );
    final nameText = NooriText(
      label,
      style: const TextStyle(
        color: noorIvory,
        fontSize: 15,
        fontWeight: FontWeight.w800,
      ),
    );
    final status = NooriText(
      done ? doneLabel : openLabel,
      style: TextStyle(
        color: done ? noorGold : const Color(0xFFD0E4D8),
        fontSize: 11,
      ),
    );
    return Semantics(
      label: label,
      checked: done,
      button: true,
      onTap: onToggle,
      child: ExcludeSemantics(
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(14),
          child: Ink(
            decoration: noorPanel(radius: 14, selected: done),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: onToggle,
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: prayers ? 57 : 102),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 7,
                  ),
                  child:
                      prayers
                          ? Row(
                            children: [
                              iconTile,
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [nameText, status],
                                ),
                              ),
                              const SizedBox(width: 5),
                              check,
                            ],
                          )
                          : Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Row(children: [iconTile, const Spacer(), check]),
                              const SizedBox(height: 5),
                              nameText,
                              status,
                            ],
                          ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
