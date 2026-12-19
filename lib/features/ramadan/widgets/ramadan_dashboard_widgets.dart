import 'dart:ui' show FontFeature;

import 'package:hijri_date_time/hijri_date_time.dart';
import 'package:material_ui/material_ui.dart';
import 'package:islamic_app/shared/widgets/noori_text.dart';

import '../../../core/localization/app_strings.dart';
import '../../../shared/widgets/noor_emerald_style.dart';

HijriDateTime ramadanHijri(DateTime date, int offset) =>
    HijriDateTime.fromGregorian(
      DateTime(date.year, date.month, date.day),
    ).add(Duration(days: offset));

/// Current Ramadan's first day, or the next calculated first day.
DateTime? ramadanStart(DateTime now, int offset) {
  final day = DateTime.utc(now.year, now.month, now.day);
  final hijri = ramadanHijri(day, offset);
  if (hijri.month == 9) {
    return day.subtract(Duration(days: hijri.day - 1));
  }
  for (var delta = 1; delta <= 370; delta++) {
    final date = day.add(Duration(days: delta));
    final candidate = ramadanHijri(date, offset);
    if (candidate.month == 9 && candidate.day == 1) return date;
  }
  return null;
}

String ramadanDate(DateTime date, AppStrings strings) {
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
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  final month = (strings.lang == 'bn' ? bn : en)[date.month - 1];
  return '${strings.digits(date.day)} $month';
}

/// Shared status panel for the Home banner and the Ramadan Corner.
class RamadanStatusPanel extends StatelessWidget {
  const RamadanStatusPanel({super.key, this.label, this.value, this.location});

  final String? label;
  final Widget? value;
  final Widget? location;

  @override
  Widget build(BuildContext context) {
    final hasStatus = label != null || value != null;
    if (!hasStatus) {
      return Align(alignment: Alignment.centerRight, child: location);
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        color: const Color(0xBB082D22),
        border: Border.all(color: const Color(0x88E3BE70)),
      ),
      child: Row(
        children: [
          Expanded(
            flex: 6,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (label != null)
                  NooriText(
                    label!,
                    style: const TextStyle(
                      color: Color(0xFFD3E7DA),
                      fontSize: 12,
                    ),
                  ),
                if (label != null && value != null) const SizedBox(height: 3),
                if (value != null)
                  DefaultTextStyle.merge(
                    style: const TextStyle(
                      color: noorGold,
                      fontSize: 27,
                      fontWeight: FontWeight.w900,
                    ),
                    child: value!,
                  ),
              ],
            ),
          ),
          if (location != null) ...[
            const SizedBox(width: 8),
            Flexible(flex: 4, child: location!),
          ],
        ],
      ),
    );
  }
}

/// Scales only when needed so all digits fit beside the location selector.
class RamadanCountdownText extends StatelessWidget {
  const RamadanCountdownText(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    alignment: Alignment.centerLeft,
    child: NooriText(
      text,
      maxLines: 1,
      softWrap: false,
      style: const TextStyle(fontFeatures: [FontFeature.tabularFigures()]),
    ),
  );
}

/// Compact location selector beside a Ramadan countdown.
class RamadanLocationChip extends StatelessWidget {
  const RamadanLocationChip({
    super.key,
    required this.cityName,
    required this.onTap,
  });
  final String cityName;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: const Color(0xEE0C342B),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
      side: const BorderSide(color: Color(0x80E3BE70)),
    ),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44, maxWidth: 145),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 5),
          child: Row(
            children: [
              const Icon(Icons.location_on_outlined, color: noorGold, size: 16),
              const SizedBox(width: 4),
              Expanded(
                child: NooriText(
                  cityName,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: noorIvory,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const Icon(Icons.expand_more_rounded, color: noorGold, size: 16),
            ],
          ),
        ),
      ),
    ),
  );
}

/// The same two timetable cards appear in the Home banner and Ramadan Corner.
class RamadanMealTimes extends StatelessWidget {
  const RamadanMealTimes({
    super.key,
    required this.suhoorTitle,
    required this.suhoorTime,
    this.suhoorNote,
    required this.iftarTitle,
    required this.iftarTime,
    this.iftarNote,
  });

  final String suhoorTitle;
  final String suhoorTime;
  final String? suhoorNote;
  final String iftarTitle;
  final String iftarTime;
  final String? iftarNote;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final stack =
          constraints.maxWidth < 294 ||
          MediaQuery.textScalerOf(context).scale(16) > 25;
      final suhoor = _RamadanMealTime(
        icon: Icons.wb_twilight_rounded,
        title: suhoorTitle,
        time: suhoorTime,
        note: suhoorNote,
      );
      final iftar = _RamadanMealTime(
        icon: Icons.sunny,
        title: iftarTitle,
        time: iftarTime,
        note: iftarNote,
        sunset: true,
      );
      return stack
          ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [suhoor, const SizedBox(height: 8), iftar],
          )
          : Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: suhoor),
              const SizedBox(width: 8),
              Expanded(child: iftar),
            ],
          );
    },
  );
}

class _RamadanMealTime extends StatelessWidget {
  const _RamadanMealTime({
    required this.icon,
    required this.title,
    required this.time,
    required this.note,
    this.sunset = false,
  });

  final IconData icon;
  final String title;
  final String time;
  final String? note;
  final bool sunset;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(16),
      border: Border.all(
        color: sunset ? const Color(0xFF9C8756) : const Color(0xFF488973),
      ),
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors:
            sunset
                ? const [Color(0xFF554B31), Color(0xFF19382A)]
                : const [Color(0xFF175746), Color(0xFF0B382D)],
      ),
    ),
    padding: const EdgeInsets.all(12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: noorGold, size: 22),
        const SizedBox(height: 6),
        NooriText(
          title,
          style: const TextStyle(color: noorIvory, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 3),
        FittedBox(
          alignment: Alignment.centerLeft,
          fit: BoxFit.scaleDown,
          child: NooriText(
            time,
            softWrap: false,
            style: const TextStyle(
              color: noorGold,
              fontSize: 20,
              fontWeight: FontWeight.w900,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ),
        if (note != null) ...[
          const SizedBox(height: 3),
          NooriText(
            note!,
            style: const TextStyle(color: Color(0xFFD2E5D8), fontSize: 11),
          ),
        ],
      ],
    ),
  );
}

class RamadanArtwork extends StatelessWidget {
  const RamadanArtwork({super.key});

  @override
  Widget build(BuildContext context) => const DecoratedBox(
    decoration: BoxDecoration(
      image: DecorationImage(
        image: AssetImage('assets/images/noor_emerald_mosque.webp'),
        fit: BoxFit.cover,
        alignment: Alignment.centerRight,
      ),
    ),
    child: DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFA0D3E2E), Color(0xE508392A), Color(0x42052A21)],
          stops: [0, .47, 1],
        ),
      ),
      child: SizedBox.expand(),
    ),
  );
}

class RamadanCornerTeaser extends StatelessWidget {
  const RamadanCornerTeaser({
    super.key,
    required this.strings,
    required this.now,
    required this.hijriOffset,
    required this.district,
    required this.onOpen,
  });
  final AppStrings strings;
  final DateTime now;
  final int hijriOffset;
  final String? district;
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final bn = strings.lang == 'bn';
    final hijri = ramadanHijri(now, hijriOffset);
    final inSeason = hijri.month == 9;
    final start = inSeason ? null : ramadanStart(now, hijriOffset);
    final caption =
        inSeason
            ? (bn ? 'চলতি রমজান' : 'Current Ramadan')
            : (bn ? 'সম্ভাব্য শুরু' : 'Estimated start');
    final date =
        inSeason
            ? (bn
                ? '${strings.digits(hijri.day)} রমজান'
                : 'Ramadan ${hijri.day}')
            : start != null
            ? ramadanDate(start, strings)
            : '–';
    return ClipRRect(
      borderRadius: BorderRadius.circular(19),
      child: Stack(
        children: [
          const Positioned.fill(child: RamadanArtwork()),
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  border: Border.all(color: const Color(0xFFAA945A)),
                  borderRadius: BorderRadius.circular(19),
                ),
              ),
            ),
          ),
          Material(
            type: MaterialType.transparency,
            child: InkWell(
              onTap: onOpen,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 13, 14, 11),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.nightlight_round,
                          color: noorGold,
                          size: 25,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: NooriText(
                            bn ? 'রমজান কর্নার' : 'Ramadan Corner',
                            style: const TextStyle(
                              color: noorGold,
                              fontSize: 19,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                        const Icon(Icons.chevron_right, color: noorGold),
                      ],
                    ),
                    const SizedBox(height: 11),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: _TeaserTile(
                            label: caption,
                            value: date,
                            icon: Icons.calendar_month_outlined,
                          ),
                        ),
                        const SizedBox(width: 7),
                        Expanded(
                          child: _TeaserTile(
                            label: bn ? 'জেলা' : 'District',
                            value: district ?? (bn ? 'লোড হচ্ছে' : 'Loading'),
                            icon: Icons.location_on_outlined,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    NooriText(
                      bn
                          ? 'সেহরি ও ইফতারের সময়সূচি দেখুন'
                          : 'View the Suhoor and Iftar timetable',
                      style: const TextStyle(
                        color: noorIvory,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TeaserTile extends StatelessWidget {
  const _TeaserTile({
    required this.label,
    required this.value,
    required this.icon,
  });
  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: const Color(0xDA0A2E23),
      border: Border.all(color: const Color(0xFF4B806C)),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 15, color: noorGold),
              const SizedBox(width: 5),
              Expanded(
                child: NooriText(
                  label,
                  style: const TextStyle(
                    color: Color(0xFFD2E4D7),
                    fontSize: 11,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          NooriText(
            value,
            style: const TextStyle(
              color: noorIvory,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    ),
  );
}
