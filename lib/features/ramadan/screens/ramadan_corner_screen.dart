import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hijri_date_time/hijri_date_time.dart';

import '../../../core/localization/app_strings.dart';
import '../../../core/services/prefs.dart';
import '../../../shared/widgets/noor_emerald_style.dart';
import '../widgets/ramadan_dashboard_widgets.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/time/bangladesh_clock.dart';
import '../../home/services/prayer_calculator.dart';
import '../../home/models/home_city.dart';

class RamadanCornerScreen extends ConsumerStatefulWidget {
  final String cityName;
  final double latitude;
  final double longitude;
  final PrayerCalculation calculation;
  final bool hanafi;
  final int hijriOffset;
  final List<HomeCity> cities;
  final Future<void> Function(HomeCity) onCityChanged;

  const RamadanCornerScreen({
    super.key,
    required this.cityName,
    required this.latitude,
    required this.longitude,
    required this.calculation,
    required this.hanafi,
    required this.hijriOffset,
    required this.cities,
    required this.onCityChanged,
  });

  @override
  ConsumerState<RamadanCornerScreen> createState() =>
      _RamadanCornerScreenState();
}

class _RamadanCornerScreenState extends ConsumerState<RamadanCornerScreen> {
  late DateTime _now;
  Timer? _clock;
  late List<_RamadanDay> _ramadanCalendar;
  late String _cityName;
  late double _latitude;
  late double _longitude;
  final _timetableKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    _now = bangladeshWallClock(ref.read(appClockProvider)());
    _cityName = widget.cityName;
    _latitude = widget.latitude;
    _longitude = widget.longitude;
    _ramadanCalendar = _calendar();
    _clock = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        final updated = bangladeshWallClock(ref.read(appClockProvider)());
        final newDay =
            updated.year != _now.year ||
            updated.month != _now.month ||
            updated.day != _now.day;
        setState(() {
          _now = updated;
          if (newDay) _ramadanCalendar = _calendar();
        });
      }
    });
  }

  @override
  void dispose() {
    _clock?.cancel();
    super.dispose();
  }

  HijriDateTime _hijri(DateTime date) => ramadanHijri(date, widget.hijriOffset);

  List<_RamadanDay> _calendar() {
    final start = ramadanStart(_now, widget.hijriOffset);
    if (start == null) return const [];
    final days = <_RamadanDay>[];
    for (var index = 0; index < 30; index++) {
      final date = start.add(Duration(days: index));
      final hijri = _hijri(date);
      if (hijri.month != 9) break;
      final times = DailyPrayerTimes.calculate(
        latitude: _latitude,
        longitude: _longitude,
        date: date,
        hanafi: widget.hanafi,
        method: widget.calculation,
      );
      days.add(
        _RamadanDay(
          hijriDay: hijri.day,
          date: date,
          fajr: times.fajr,
          maghrib: times.maghrib,
        ),
      );
    }
    return days;
  }

  Future<void> _chooseDistrict(AppStrings strings) async {
    if (widget.cities.isEmpty) return;
    final currentCityId =
        widget.cities
            .where((item) => item.name(strings.lang) == _cityName)
            .map((item) => item.id)
            .firstOrNull;
    final selected = await showDialog<HomeCity>(
      context: context,
      builder:
          (dialogContext) => AlertDialog(
            title: Text(
              strings.lang == 'bn' ? 'জেলা পরিবর্তন করুন' : 'Change district',
            ),
            content: SizedBox(
              width: double.maxFinite,
              height: 460,
              child: ListView.builder(
                itemCount: widget.cities.length,
                itemBuilder: (context, index) {
                  final city = widget.cities[index];
                  return RadioListTile<String>(
                    value: city.id,
                    groupValue: currentCityId,
                    title: Text(city.name(strings.lang)),
                    onChanged: (_) => Navigator.of(dialogContext).pop(city),
                  );
                },
              ),
            ),
          ),
    );
    if (selected == null || !mounted) return;
    setState(() {
      _cityName = selected.name(strings.lang);
      _latitude = selected.lat;
      _longitude = selected.lng;
      _ramadanCalendar = _calendar();
    });
    await widget.onCityChanged(selected);
  }

  String _time(DateTime value, AppStrings strings) {
    final hourValue = value.hour % 12 == 0 ? 12 : value.hour % 12;
    final period = value.hour >= 12 ? 'PM' : 'AM';
    final time =
        '${hourValue.toString().padLeft(2, '0')}:${value.minute.toString().padLeft(2, '0')}';
    return '${strings.digits(time)} $period';
  }

  String _countdown(Duration value, AppStrings strings) {
    if (value.isNegative) value = Duration.zero;
    final hours = value.inHours.toString().padLeft(2, '0');
    final minutes = value.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = value.inSeconds.remainder(60).toString().padLeft(2, '0');
    return strings.digits('$hours:$minutes:$seconds');
  }

  Future<void> _showDayDetails(_RamadanDay day, AppStrings strings) async {
    final bn = strings.lang == 'bn';
    await showDialog<void>(
      context: context,
      builder:
          (dialogContext) => AlertDialog(
            key: Key('ramadan_day_details_${day.hijriDay}'),
            backgroundColor: const Color(0xFF0C3A2D),
            surfaceTintColor: Colors.transparent,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(22),
              side: const BorderSide(color: Color(0xFFB6A068)),
            ),
            titleTextStyle: const TextStyle(
              color: noorGold,
              fontSize: 22,
              fontWeight: FontWeight.w900,
            ),
            contentTextStyle: const TextStyle(color: noorIvory, fontSize: 14),
            scrollable: true,
            title: Text(
              bn
                  ? '${strings.digits(day.hijriDay)} রমজান'
                  : 'Ramadan day ${day.hijriDay}',
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(ramadanDate(day.date, strings)),
                const SizedBox(height: 16),
                _detailLine(
                  Icons.nights_stay_rounded,
                  bn ? 'সেহরি শেষ / ফজর শুরু' : 'Suhoor ends / Fajr begins',
                  _time(day.fajr, strings),
                ),
                const SizedBox(height: 12),
                _detailLine(
                  Icons.wb_twilight_rounded,
                  bn ? 'ইফতার / মাগরিব শুরু' : 'Iftar / Maghrib begins',
                  _time(day.maghrib, strings),
                ),
                const SizedBox(height: 12),
                Text(
                  bn
                      ? 'সময়গুলো নির্বাচিত জেলার হিসাব অনুযায়ী। স্থানীয় চাঁদ দেখা ও সরকারি ঘোষণার সঙ্গে তারিখ মিলিয়ে নিন।'
                      : 'Times use the selected district. Confirm the date with local moon-sighting and official announcements.',
                  style: const TextStyle(
                    color: Color(0xFFD2E5D8),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                style: TextButton.styleFrom(foregroundColor: noorGold),
                child: Text(bn ? 'বন্ধ করুন' : 'Close'),
              ),
            ],
          ),
    );
  }

  Widget _detailLine(IconData icon, String label, String time) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: AppColors.primaryAccent, size: 22),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 3),
              Text(
                time,
                style: Theme.of(
                  context,
                ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _fastingKey(DateTime day) {
    final month = day.month.toString().padLeft(2, '0');
    final date = day.day.toString().padLeft(2, '0');
    return 'ramadan_fast_completed_${day.year}-$month-$date';
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(stringsProvider);
    final bn = strings.lang == 'bn';
    final todayHijri = _hijri(_now);
    final isRamadan = todayHijri.month == 9;
    final today = DateTime(_now.year, _now.month, _now.day);
    final calendar = _ramadanCalendar;
    final timetableDate =
        isRamadan || calendar.isEmpty ? today : calendar.first.date;
    final todayTimes = DailyPrayerTimes.calculate(
      latitude: _latitude,
      longitude: _longitude,
      date: timetableDate,
      hanafi: widget.hanafi,
      method: widget.calculation,
    );
    final tomorrowTimes = DailyPrayerTimes.calculate(
      latitude: _latitude,
      longitude: _longitude,
      date: timetableDate.add(const Duration(days: 1)),
      hanafi: widget.hanafi,
      method: widget.calculation,
    );
    final nextFajr =
        _now.isBefore(todayTimes.fajr) ? todayTimes.fajr : tomorrowTimes.fajr;
    final nextIftar =
        _now.isBefore(todayTimes.maghrib)
            ? todayTimes.maghrib
            : tomorrowTimes.maghrib;
    final target =
        isRamadan && _now.isBefore(todayTimes.fajr)
            ? todayTimes.fajr
            : isRamadan && _now.isBefore(todayTimes.maghrib)
            ? todayTimes.maghrib
            : nextFajr;
    final targetLabel =
        target == nextIftar
            ? (bn ? 'ইফতার পর্যন্ত বাকি' : 'Time until Iftar')
            : (bn ? 'সেহরি শেষ হতে বাকি' : 'Time until Suhoor ends');

    final prefs = ref.watch(sharedPrefsProvider);
    final fastingKey = _fastingKey(today);
    final completed = prefs.getBool(fastingKey) ?? false;
    final note =
        bn
            ? 'সময় নির্বাচিত জেলা ও গণনাপদ্ধতির ভিত্তিতে। রমজানের তারিখ স্থানীয় চাঁদ দেখা ও সরকারি ঘোষণার সঙ্গে মিলিয়ে নিন।'
            : 'Times use the selected district and calculation method. Confirm Ramadan dates with local moon-sighting and official announcements.';

    return Scaffold(
      backgroundColor: noorEmerald,
      appBar: noorMasthead(title: bn ? 'রমজান কর্নার' : 'Ramadan Corner'),
      body: ListView(
        key: const Key('ramadan_corner_dashboard'),
        padding: const EdgeInsets.fromLTRB(14, 8, 14, 28),
        children: [
          ClipRRect(
            key: const Key('ramadan_corner_hero'),
            borderRadius: BorderRadius.circular(23),
            child: Stack(
              children: [
                const Positioned.fill(child: RamadanArtwork()),
                Positioned.fill(
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(23),
                        border: Border.all(color: const Color(0xFFB6A068)),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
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
                            child: Text(
                              isRamadan
                                  ? (bn ? 'রমজান মুবারক' : 'Ramadan Mubarak')
                                  : (bn
                                      ? 'রমজানের প্রস্তুতি'
                                      : 'Preparing for Ramadan'),
                              style: const TextStyle(
                                color: noorGold,
                                fontSize: 21,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 7),
                      Text(
                        isRamadan
                            ? '${strings.digits(todayHijri.day)} ${bn ? 'রমজান' : 'Ramadan'} ${strings.digits(todayHijri.year)}'
                            : calendar.isNotEmpty
                            ? (bn
                                ? 'পরবর্তী রমজান • ${strings.digits(_hijri(calendar.first.date).year)} হিজরি'
                                : 'Next Ramadan • ${_hijri(calendar.first.date).year} AH')
                            : (bn
                                ? 'রমজানের তারিখ পাওয়া যায়নি'
                                : 'Ramadan date unavailable'),
                        style: const TextStyle(color: noorIvory, fontSize: 13),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        isRamadan
                            ? targetLabel
                            : (bn ? 'সম্ভাব্য শুরু' : 'Estimated start'),
                        style: const TextStyle(
                          color: Color(0xFFD3E7DA),
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        isRamadan
                            ? _countdown(target.difference(_now), strings)
                            : calendar.isNotEmpty
                            ? ramadanDate(calendar.first.date, strings)
                            : '–',
                        key: const Key('ramadan_corner_primary_status'),
                        style: const TextStyle(
                          color: noorIvory,
                          fontSize: 27,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 11),
                      OutlinedButton.icon(
                        key: const Key('ramadan_change_district'),
                        onPressed:
                            widget.cities.isEmpty
                                ? null
                                : () => _chooseDistrict(strings),
                        icon: const Icon(Icons.location_on_outlined, size: 20),
                        label: Text(_cityName),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 46),
                          foregroundColor: noorGold,
                          backgroundColor: const Color(0xDE082B22),
                          side: const BorderSide(color: Color(0xA3E8C578)),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 15),
          _sectionTitle(
            icon: Icons.schedule_rounded,
            title:
                isRamadan
                    ? (bn ? 'আজকের সেহরি ও ইফতার' : 'Today’s Suhoor and Iftar')
                    : (bn
                        ? 'প্রথম দিনের সম্ভাব্য সময়'
                        : 'Estimated first-day times'),
          ),
          const SizedBox(height: 8),
          if (isRamadan || calendar.isNotEmpty)
            LayoutBuilder(
              builder: (context, constraints) {
                final stack =
                    constraints.maxWidth < 294 ||
                    MediaQuery.textScalerOf(context).scale(16) > 25;
                final cards = [
                  _timeCard(
                    icon: Icons.wb_twilight_rounded,
                    title: bn ? 'সেহরি শেষ' : 'Suhoor ends',
                    time: _time(todayTimes.fajr, strings),
                    note: bn ? 'ফজরের ওয়াক্ত শুরু' : 'Fajr begins',
                  ),
                  _timeCard(
                    icon: Icons.sunny,
                    title: bn ? 'ইফতার' : 'Iftar',
                    time: _time(todayTimes.maghrib, strings),
                    note: bn ? 'মাগরিবের ওয়াক্ত শুরু' : 'Maghrib begins',
                    sunset: true,
                  ),
                ];
                return stack
                    ? Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [cards[0], const SizedBox(height: 8), cards[1]],
                    )
                    : Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: cards[0]),
                        const SizedBox(width: 8),
                        Expanded(child: cards[1]),
                      ],
                    );
              },
            ),
          if (isRamadan) ...[
            const SizedBox(height: 10),
            Container(
              decoration: noorPanel(radius: 15, selected: completed),
              child: SwitchListTile(
                key: const Key('ramadan_fast_tracker'),
                activeThumbColor: noorGold,
                activeTrackColor: const Color(0xFF28856B),
                inactiveThumbColor: const Color(0xFFC6DDCF),
                inactiveTrackColor: const Color(0xFF284C40),
                trackOutlineColor: const WidgetStatePropertyAll(
                  Color(0xFF78A894),
                ),
                value: completed,
                secondary: const Icon(
                  Icons.check_circle_outline,
                  color: noorGold,
                ),
                title: Text(
                  bn ? 'আজকের রোজা সম্পন্ন' : 'Today’s fast completed',
                  style: const TextStyle(
                    color: noorIvory,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                onChanged: (value) async {
                  await prefs.setBool(fastingKey, value);
                  if (mounted) setState(() {});
                },
              ),
            ),
          ],
          const SizedBox(height: 9),
          Text(
            bn
                ? 'সেহরির শেষ সময় ফজরের শুরু; আলাদা বাধ্যতামূলক ইমসাক সময় নেই।'
                : 'Suhoor ends at Fajr; a separate Imsak cutoff is not required.',
            style: const TextStyle(color: Color(0xFFD2E5D8), fontSize: 12),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            key: const Key('ramadan_jump_to_calendar'),
            onPressed:
                calendar.isEmpty
                    ? null
                    : () {
                      final target = _timetableKey.currentContext;
                      if (target != null)
                        Scrollable.ensureVisible(
                          target,
                          duration:
                              MediaQuery.disableAnimationsOf(context)
                                  ? Duration.zero
                                  : const Duration(milliseconds: 300),
                          curve: Curves.easeOut,
                        );
                    },
            icon: const Icon(Icons.calendar_month_rounded),
            label: Text(bn ? 'পুরো মাসের সময়সূচি' : 'View full month'),
            style: OutlinedButton.styleFrom(
              foregroundColor: noorGold,
              minimumSize: const Size(0, 46),
              side: const BorderSide(color: Color(0xB0E3BF71)),
              backgroundColor: const Color(0xFF114635),
            ),
          ),
          const SizedBox(height: 18),
          KeyedSubtree(
            key: _timetableKey,
            child: _sectionTitle(
              icon: Icons.calendar_today_outlined,
              title: bn ? 'রমজানের সময়সূচি' : 'Ramadan timetable',
            ),
          ),
          const SizedBox(height: 7),
          if (calendar.isEmpty)
            Padding(
              padding: const EdgeInsets.all(12),
              child: Text(
                bn
                    ? 'রমজানের তারিখের হিসাব পাওয়া যায়নি।'
                    : 'Could not calculate Ramadan dates.',
                style: const TextStyle(color: noorIvory),
              ),
            )
          else
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Material(
                color: const Color(0xFF0B392C),
                child: Column(
                  children: [
                    ColoredBox(
                      color: const Color(0xFF19513E),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 10,
                        ),
                        child: _calendarColumns([
                          bn ? 'রোজা' : 'Day',
                          bn ? 'তারিখ' : 'Date',
                          bn ? 'সেহরি' : 'Suhoor',
                          bn ? 'ইফতার' : 'Iftar',
                        ], header: true),
                      ),
                    ),
                    for (final day in calendar) ...[
                      const Divider(height: 1, color: Color(0xFF326451)),
                      Ink(
                        color:
                            isRamadan && day.hijriDay == todayHijri.day
                                ? const Color(0xFF1B523F)
                                : null,
                        child: InkWell(
                          key: Key('ramadan_calendar_day_${day.hijriDay}'),
                          onTap: () => _showDayDetails(day, strings),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 10,
                            ),
                            child: _calendarColumns(
                              [
                                strings.digits(day.hijriDay),
                                ramadanDate(day.date, strings),
                                _time(day.fajr, strings),
                                _time(day.maghrib, strings),
                              ],
                              selected:
                                  isRamadan && day.hijriDay == todayHijri.day,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          const SizedBox(height: 13),
          Container(
            decoration: noorPanel(radius: 15),
            padding: const EdgeInsets.all(11),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.info_outline_rounded,
                  size: 18,
                  color: noorGold,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    note,
                    style: const TextStyle(
                      color: Color(0xFFD2E5D8),
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle({required IconData icon, required String title}) =>
      Semantics(
        header: true,
        child: Row(
          children: [
            Icon(icon, color: noorGold, size: 20),
            const SizedBox(width: 7),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  color: noorGold,
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      );

  Widget _calendarColumns(
    List<String> values, {
    bool header = false,
    bool selected = false,
  }) => Row(
    children: [
      for (var index = 0; index < values.length; index++)
        Expanded(
          flex:
              index == 0
                  ? 6
                  : index == 1
                  ? 11
                  : 10,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: Text(
              values[index],
              textAlign: index >= 2 ? TextAlign.center : TextAlign.start,
              style: TextStyle(
                color: header || selected ? noorGold : noorIvory,
                fontSize: 12,
                fontWeight:
                    header || selected ? FontWeight.w800 : FontWeight.w500,
              ),
            ),
          ),
        ),
      Icon(
        Icons.chevron_right_rounded,
        size: 14,
        color: header ? Colors.transparent : noorGold,
      ),
    ],
  );

  Widget _timeCard({
    required IconData icon,
    required String title,
    required String time,
    required String note,
    bool sunset = false,
  }) {
    return Container(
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
          Text(
            title,
            style: const TextStyle(
              color: noorIvory,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            time,
            style: const TextStyle(
              color: noorGold,
              fontSize: 20,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            note,
            style: const TextStyle(color: Color(0xFFD2E5D8), fontSize: 11),
          ),
        ],
      ),
    );
  }
}

class _RamadanDay {
  final int hijriDay;
  final DateTime date;
  final DateTime fajr;
  final DateTime maghrib;

  const _RamadanDay({
    required this.hijriDay,
    required this.date,
    required this.fajr,
    required this.maghrib,
  });
}
