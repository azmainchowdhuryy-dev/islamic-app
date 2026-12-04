import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hijri_date_time/hijri_date_time.dart';

import '../../../core/localization/app_strings.dart';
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
  ConsumerState<RamadanCornerScreen> createState() => _RamadanCornerScreenState();
}

class _RamadanCornerScreenState extends ConsumerState<RamadanCornerScreen> {
  late DateTime _now;
  Timer? _clock;
  late List<_RamadanDay> _ramadanCalendar;
  late String _cityName;
  late double _latitude;
  late double _longitude;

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
        setState(() => _now = bangladeshWallClock(ref.read(appClockProvider)()));
      }
    });
  }

  @override
  void dispose() {
    _clock?.cancel();
    super.dispose();
  }

  HijriDateTime _hijri(DateTime date) => HijriDateTime.fromGregorian(
        DateTime(date.year, date.month, date.day),
      ).add(Duration(days: widget.hijriOffset));

  DateTime? _nextRamadanStart() {
    final today = DateTime(_now.year, _now.month, _now.day);
    final currentHijri = _hijri(today);
    if (currentHijri.month == 9) {
      return today.subtract(Duration(days: currentHijri.day - 1));
    }
    for (var day = 0; day <= 370; day++) {
      final date = today.add(Duration(days: day));
      final hijri = _hijri(date);
      if (hijri.month == 9 && hijri.day == 1) return date;
    }
    return null;
  }

  List<_RamadanDay> _calendar() {
    final start = _nextRamadanStart();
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
      days.add(_RamadanDay(
        hijriDay: hijri.day,
        date: date,
        fajr: times.fajr,
        maghrib: times.maghrib,
      ));
    }
    return days;
  }

  Future<void> _chooseDistrict(AppStrings strings) async {
    if (widget.cities.isEmpty) return;
    final currentCityId = widget.cities
        .where((item) => item.name(strings.lang) == _cityName)
        .map((item) => item.id)
        .firstOrNull;
    final selected = await showDialog<HomeCity>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(strings.lang == 'bn' ? 'জেলা পরিবর্তন করুন' : 'Change district'),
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
    if (selected == null) return;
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
    final time = '${hourValue.toString().padLeft(2, '0')}:${value.minute.toString().padLeft(2, '0')}';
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
      builder: (dialogContext) => AlertDialog(
        key: Key('ramadan_day_details_${day.hijriDay}'),
        title: Text(
          bn
              ? '${strings.digits(day.hijriDay)} রমজান'
              : 'Ramadan day ${day.hijriDay}',
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(_date(day.date, strings)),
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
              style: Theme.of(dialogContext).textTheme.bodySmall,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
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
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _date(DateTime date, AppStrings strings) {
    const monthsBn = [
      'জানুয়ারি', 'ফেব্রুয়ারি', 'মার্চ', 'এপ্রিল', 'মে', 'জুন',
      'জুলাই', 'আগস্ট', 'সেপ্টেম্বর', 'অক্টোবর', 'নভেম্বর', 'ডিসেম্বর',
    ];
    const monthsEn = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    final month = strings.lang == 'bn'
        ? monthsBn[date.month - 1]
        : monthsEn[date.month - 1];
    return '${strings.digits(date.day)} $month';
  }

  @override
  Widget build(BuildContext context) {
    final strings = ref.watch(stringsProvider);
    final bn = strings.lang == 'bn';
    final todayHijri = _hijri(_now);
    final isRamadan = todayHijri.month == 9;
    final today = DateTime(_now.year, _now.month, _now.day);
    final calendar = _ramadanCalendar;
    final timetableDate = isRamadan || calendar.isEmpty
        ? today
        : calendar.first.date;
    final todayTimes = DailyPrayerTimes.calculate(
      latitude: widget.latitude,
      longitude: widget.longitude,
      date: timetableDate,
      hanafi: widget.hanafi,
      method: widget.calculation,
    );
    final tomorrowTimes = DailyPrayerTimes.calculate(
      latitude: widget.latitude,
      longitude: widget.longitude,
      date: timetableDate.add(const Duration(days: 1)),
      hanafi: widget.hanafi,
      method: widget.calculation,
    );
    final nextFajr = _now.isBefore(todayTimes.fajr)
        ? todayTimes.fajr
        : tomorrowTimes.fajr;
    final nextIftar = _now.isBefore(todayTimes.maghrib)
        ? todayTimes.maghrib
        : tomorrowTimes.maghrib;
    final target = isRamadan && _now.isBefore(todayTimes.fajr)
        ? todayTimes.fajr
        : isRamadan && _now.isBefore(todayTimes.maghrib)
            ? todayTimes.maghrib
            : nextFajr;
    final targetLabel = target == nextIftar
        ? (bn ? 'ইফতার পর্যন্ত বাকি' : 'Time until Iftar')
        : (bn ? 'সেহরি শেষ হতে বাকি' : 'Time until Suhoor ends');

    return Scaffold(
      appBar: AppBar(
        title: Text(bn ? 'রমজান কর্নার' : 'Ramadan Corner'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            key: const Key('ramadan_corner_hero'),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF0B3B36), Color(0xFF17665A)],
              ),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.nightlight_round, color: Color(0xFFFFD98A), size: 28),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        bn ? 'রমজান মুবারক' : 'Ramadan Mubarak',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 23,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  isRamadan
                      ? '${strings.digits(todayHijri.day)} ${bn ? 'রমজান' : 'Ramadan'} ${strings.digits(todayHijri.year)}'
                      : calendar.isNotEmpty
                          ? (bn
                              ? 'পরবর্তী রমজান • ${strings.digits(_hijri(calendar.first.date).year)} হিজরি'
                              : 'Next Ramadan • ${_hijri(calendar.first.date).year} AH')
                          : (bn ? 'রমজানের তারিখ পাওয়া যায়নি' : 'Ramadan date unavailable'),
                  style: const TextStyle(color: Colors.white70, fontSize: 14),
                ),
                const SizedBox(height: 16),
                Text(
                  isRamadan
                      ? targetLabel
                      : bn
                          ? 'পরবর্তী রমজানের সম্ভাব্য সময়'
                          : 'Estimated next Ramadan',
                  style: const TextStyle(color: Colors.white70, fontSize: 13),
                ),
                const SizedBox(height: 5),
                Text(
                  isRamadan
                      ? _countdown(target.difference(_now), strings)
                      : calendar.isNotEmpty
                          ? _date(calendar.first.date, strings)
                          : (bn ? 'তারিখ পাওয়া যায়নি' : 'Date unavailable'),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 27,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(height: 10),
                const SizedBox(height: 4),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    key: const Key('ramadan_change_district'),
                    onPressed: () => _chooseDistrict(strings),
                    icon: const Icon(Icons.location_on_outlined, size: 22),
                    label: Text(
                      '${bn ? 'জেলা পরিবর্তন করুন' : 'Change district'}  •  $_cityName',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFFFFE7A8),
                      side: const BorderSide(color: Color(0x99FFE7A8)),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
                      textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          if (!isRamadan)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                bn
                    ? 'পরবর্তী রমজানের প্রথম দিনের সম্ভাব্য সময়'
                    : 'Estimated times for the first day of the next Ramadan',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ),
          Row(
            children: [
              Expanded(
                child: _timeCard(
                  icon: Icons.wb_twilight_rounded,
                  title: bn ? 'সেহরি শেষ' : 'Suhoor ends',
                  time: _time(todayTimes.fajr, strings),
                  note: bn ? 'ফজরের ওয়াক্ত শুরু' : 'Fajr begins',
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _timeCard(
                  icon: Icons.wb_sunny_outlined,
                  title: bn ? 'ইফতার' : 'Iftar',
                  time: _time(todayTimes.maghrib, strings),
                  note: bn ? 'মাগরিবের ওয়াক্ত শুরু' : 'Maghrib begins',
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            bn
                ? 'সেহরি শেষের সময় ফজরের শুরু। ইমসাকের সময়কে আলাদা বাধ্যতামূলক সীমা হিসেবে দেখানো হয়নি।'
                : 'Suhoor ends when Fajr begins. Imsak is not presented as a separate obligatory cutoff.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
          ),
          const SizedBox(height: 20),
          Text(
            bn ? 'রমজানের সময়সূচি' : 'Ramadan timetable',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(height: 8),
          if (calendar.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  bn ? 'রমজানের তারিখের হিসাব পাওয়া যায়নি।' : 'Could not calculate Ramadan dates.',
                ),
              ),
            )
          else
            Card(
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  Container(
                    color: Theme.of(context).colorScheme.surfaceContainerHighest,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    child: Row(
                      children: [
                        Expanded(child: Text(bn ? 'রোজা' : 'Day', style: const TextStyle(fontWeight: FontWeight.w700))),
                        Expanded(child: Text(bn ? 'তারিখ' : 'Date', style: const TextStyle(fontWeight: FontWeight.w700))),
                        Expanded(child: Text(bn ? 'সেহরি শেষ' : 'Suhoor', textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w700))),
                        Expanded(child: Text(bn ? 'ইফতার' : 'Iftar', textAlign: TextAlign.end, style: const TextStyle(fontWeight: FontWeight.w700))),
                      ],
                    ),
                  ),
                  for (var index = 0; index < calendar.length; index++) ...[
                    if (index > 0) const Divider(height: 1),
                    InkWell(
                      key: Key('ramadan_calendar_day_${calendar[index].hijriDay}'),
                      onTap: () => _showDayDetails(calendar[index], strings),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        child: Row(
                          children: [
                            Expanded(child: Text(strings.digits(calendar[index].hijriDay))),
                            Expanded(child: Text(_date(calendar[index].date, strings))),
                            Expanded(child: Text(_time(calendar[index].fajr, strings), textAlign: TextAlign.center)),
                            Expanded(child: Text(_time(calendar[index].maghrib, strings), textAlign: TextAlign.end)),
                            const SizedBox(width: 3),
                            Icon(Icons.chevron_right_rounded, size: 17,
                              color: Theme.of(context).colorScheme.onSurfaceVariant),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          const SizedBox(height: 12),
          Text(
            bn
                ? 'সময়গুলো নির্বাচিত জেলার নামাজের সময় গণনা পদ্ধতি অনুযায়ী হিসাব করা হয়েছে। স্থানীয় চাঁদ দেখা ও সরকারি ঘোষণার সঙ্গে হিজরি তারিখ মিলিয়ে নিন।'
                : 'Times are calculated using the selected district and prayer calculation method. Confirm the Hijri date against local moon-sighting and official announcements.',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
          ),
        ],
      ),
    );
  }

  Widget _timeCard({
    required IconData icon,
    required String title,
    required String time,
    required String note,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: AppColors.primaryAccent, size: 22),
            const SizedBox(height: 8),
            Text(title, style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                time,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
              ),
            ),
            const SizedBox(height: 3),
            Text(note, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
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
