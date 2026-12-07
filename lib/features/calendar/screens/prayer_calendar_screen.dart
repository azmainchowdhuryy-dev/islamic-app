import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:bangla_utilities/bangla_utilities.dart';
import 'package:flutter/services.dart';
import 'package:hijri_date_time/hijri_date_time.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../home/services/prayer_calculator.dart';
import '../../../core/time/bangladesh_clock.dart';
import '../../../shared/widgets/hijri_moon_sighting_note.dart';
import '../../../shared/widgets/noor_emerald_style.dart';

const Color _background = noorEmerald;
const Color _surface = Color(0xFF0C392D);
const Color _accent = noorGold;
const Color _accentDeep = Color(0xFF1B624C);
const Color _muted = Color(0xFFC0D8CE);
const Color _divider = Color(0xFF36705D);
const Color _dangerSurface = Color(0xFF331E20);
const Color _danger = Color(0xFFFFA8A2);

String toBanglaDigits(Object value) {
  const english = '0123456789';
  const bangla = '০১২৩৪৫৬৭৮৯';
  return value.toString().split('').map((character) {
    final index = english.indexOf(character);
    return index < 0 ? character : bangla[index];
  }).join();
}

class _District {
  final String id;
  final String nameBn;
  final String nameEn;
  final double latitude;
  final double longitude;

  const _District({
    required this.id,
    required this.nameBn,
    required this.nameEn,
    required this.latitude,
    required this.longitude,
  });

  factory _District.fromJson(Map<String, dynamic> json) => _District(
    id: json['id'] as String,
    nameBn: json['name_bn'] as String,
    nameEn: json['name_en'] as String,
    latitude: (json['lat'] as num).toDouble(),
    longitude: (json['lng'] as num).toDouble(),
  );
}

class PrayerCalendarScreen extends StatefulWidget {
  const PrayerCalendarScreen({super.key});

  @override
  State<PrayerCalendarScreen> createState() => _PrayerCalendarScreenState();
}

class _PrayerCalendarScreenState extends State<PrayerCalendarScreen> {
  static const _months = [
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
  static const _weekdays = [
    'সোম',
    'মঙ্গল',
    'বুধ',
    'বৃহঃ',
    'শুক্র',
    'শনি',
    'রবি',
  ];
  static const _hijriMonths = [
    'মুহাররম',
    'সফর',
    'রবিউল আউয়াল',
    'রবিউস সানি',
    'জমাদিউল আউয়াল',
    'জুমাদাল আখিরাহ',
    'রজব',
    'শাবান',
    'রমজান',
    'শাওয়াল',
    'জিলকদ',
    'জিলহজ',
  ];

  static const _enMonths = [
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
  static const _enDays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  static const _enHijri = [
    'Muharram',
    'Safar',
    "Rabi’ al-Awwal",
    "Rabi’ al-Thani",
    'Jumada al-Awwal',
    'Jumada al-Thani',
    'Rajab',
    "Sha’ban",
    'Ramadan',
    'Shawwal',
    "Dhu al-Qa’dah",
    'Dhu al-Hijjah',
  ];
  static const _enBangla = [
    'Boishakh',
    'Joishtho',
    'Asharh',
    'Shrabon',
    'Bhadro',
    'Ashwin',
    'Kartik',
    'Ogrohayon',
    'Poush',
    'Magh',
    'Falgun',
    'Choitro',
  ];
  bool _bn = true;
  bool _monthOpen = false;

  String _s(String bn, String en) => _bn ? bn : en;
  String _digits(Object value) =>
      _bn ? toBanglaDigits(value) : value.toString();
  String get _todayLabel => _s('আজ', 'Today');
  String _monthLabel(DateTime date) =>
      '${(_bn ? _months : _enMonths)[date.month - 1]} ${_digits(date.year)}';
  String _gregorianLabel(DateTime date) =>
      '${_digits(date.day)} ${(_bn ? _months : _enMonths)[date.month - 1]}, ${_digits(date.year)}';
  String _districtName(_District district) =>
      _bn ? district.nameBn : district.nameEn;

  final Future<List<_District>> _districtsFuture = _loadDistricts();
  DateTime _selectedDate = bangladeshCalendarDate(DateTime.now());
  String _districtId = 'dhaka';
  PrayerCalculation _method = PrayerCalculation.karachi;
  int _hijriOffset = 0;
  bool _hanafi = true;
  bool _preferencesLoaded = false;

  static Future<List<_District>> _loadDistricts() async {
    final json = await rootBundle.loadString('assets/data/cities_bd.json');
    final values = jsonDecode(json) as List<dynamic>;
    final districts =
        values
            .map((value) => _District.fromJson(value as Map<String, dynamic>))
            .toList();
    if (districts.isEmpty) {
      throw const FormatException('জেলার তালিকা পাওয়া যায়নি।');
    }
    return districts;
  }

  @override
  void initState() {
    super.initState();
    _loadPreferences();
  }

  Future<void> _loadPreferences() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    final index =
        (prefs.getInt('home_calc_method') ?? 0)
            .clamp(0, PrayerCalculation.values.length - 1)
            .toInt();
    setState(() {
      _bn = prefs.getString('lang') != 'en';
      _districtId = prefs.getString('home_city') ?? 'dhaka';
      _method = PrayerCalculation.values[index];
      _hijriOffset = (prefs.getInt('hijri_offset') ?? 0).clamp(-1, 1).toInt();
      _hanafi = prefs.getBool('home_hanafi') ?? true;
      _preferencesLoaded = true;
    });
  }

  DateTime _dateOnly(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  String _time(DateTime value) {
    final hour = value.hour % 12 == 0 ? 12 : value.hour % 12;
    final hours = hour.toString().padLeft(2, '0');
    final minutes = value.minute.toString().padLeft(2, '0');
    return '${_digits('$hours:$minutes')}\u00A0${value.hour < 12 ? 'AM' : 'PM'}';
  }

  String _range(DateTime start, DateTime end) =>
      '${_time(start)} – ${_time(end)}';

  String get _calculationMethodLabel {
    switch (_method) {
      case PrayerCalculation.karachi:
        return _s('করাচি', 'Karachi');
      case PrayerCalculation.muslimWorldLeague:
        return _s('মুসলিম ওয়ার্ল্ড লীগ', 'Muslim World League');
      case PrayerCalculation.egyptian:
        return _s('মিশরীয়', 'Egyptian');
      case PrayerCalculation.dubai:
        return _s('দুবাই', 'Dubai');
    }
  }

  String get _asrMethodLabel =>
      _hanafi ? _s('হানাফি', 'Hanafi') : _s('শাফেয়ি', 'Shafi');

  DailyPrayerTimes _calculate(_District district, DateTime date) {
    return DailyPrayerTimes.calculate(
      latitude: district.latitude,
      longitude: district.longitude,
      date: date,
      hanafi: _hanafi,
      method: _method,
    );
  }

  Future<void> _setHijriOffset(int value) async {
    setState(() => _hijriOffset = value);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('hijri_offset', value);
  }

  Future<void> _setDistrict(_District district) async {
    setState(() => _districtId = district.id);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('home_city', district.id);
  }

  Future<void> _openDistrictPicker() async {
    final districts = await _districtsFuture;
    if (!mounted) return;
    final selected = await showModalBottomSheet<_District>(
      context: context,
      backgroundColor: _surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder:
          (sheetContext) => SafeArea(
            child: SizedBox(
              height: MediaQuery.of(sheetContext).size.height * 0.72,
              child: Column(
                children: [
                  const SizedBox(height: 12),
                  Container(
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(
                      color: _muted.withValues(alpha: 0.45),
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.fromLTRB(20, 18, 20, 12),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        _s('জেলা নির্বাচন করুন', 'Choose a district'),
                        style: TextStyle(
                          color: noorIvory,
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    child: ListView.separated(
                      itemCount: districts.length,
                      separatorBuilder:
                          (_, __) => const Divider(height: 1, color: _divider),
                      itemBuilder: (context, index) {
                        final district = districts[index];
                        final selectedNow = district.id == _districtId;
                        return ListTile(
                          title: Text(
                            _districtName(district),
                            style: TextStyle(
                              color: selectedNow ? _accent : noorIvory,
                              fontWeight:
                                  selectedNow
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                            ),
                          ),
                          subtitle: Text(
                            _bn ? district.nameEn : district.nameBn,
                            style: const TextStyle(color: _muted),
                          ),
                          trailing:
                              selectedNow
                                  ? const Icon(
                                    Icons.check_circle,
                                    color: _accent,
                                  )
                                  : null,
                          onTap: () => Navigator.of(sheetContext).pop(district),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
    );
    if (selected != null && mounted) await _setDistrict(selected);
  }

  Future<void> _openDatePicker() async {
    final chosen = await showDialog<DateTime>(
      context: context,
      builder:
          (_) => _BengaliDatePickerDialog(
            initialDate: _selectedDate,
            bangla: _bn,
            firstYear: 2020,
            lastYear: 2035,
          ),
    );
    if (chosen != null && mounted) {
      setState(() => _selectedDate = _dateOnly(chosen));
    }
  }

  Future<void> _shareSchedule(
    _District district,
    DailyPrayerTimes prayers,
    DailyPrayerTimes tomorrow,
  ) async {
    final date = _selectedDate;
    final bangla = BanglaDate.fromDateTime(date);
    final hijri = HijriDateTime.fromGregorian(
      date,
    ).add(Duration(days: _hijriOffset));
    final lastThird = DailyPrayerTimes.tahajjudStart(
      prayers.maghrib,
      tomorrow.fajr,
    );
    final dateBn =
        '${_digits(bangla.dayInt)} ${_bn ? bangla.monthName : _enBangla[bangla.monthInt - 1]}, ${_digits(bangla.yearInt)}';
    final dateHijri =
        '${_digits(hijri.day)} ${(_bn ? _hijriMonths : _enHijri)[hijri.month - 1]}, ${_digits(hijri.year)}';
    final shareText = [
      _s('নামাজের সময়সূচী', 'Prayer schedule'),
      "${_s('জেলা', 'District')}: ${_districtName(district)}",
      "${_s('তারিখ', 'Date')}: ${_gregorianLabel(date)}",
      "${_s('বাংলা', 'Bangla date')}: $dateBn",
      "${_s('হিজরি', 'Hijri date')}: $dateHijri",
      '',
      "${_s('ফজর', 'Fajr')}: ${_time(prayers.fajr)}",
      "${_s('সূর্যোদয়', 'Sunrise')}: ${_time(prayers.sunrise)}",
      "${_s('যুহর', 'Dhuhr')}: ${_time(prayers.dhuhr)}",
      "${_s('আসর', 'Asr')}: ${_time(prayers.asr)}",
      "${_s('মাগরিব', 'Maghrib')}: ${_time(prayers.maghrib)}",
      "${_s('ইশা', 'Isha')}: ${_time(prayers.isha)}",
      "${_s('রাতের শেষ ১/৩ শুরু', 'Last third of the night starts')}: ${_time(lastThird)}",
      '',
      _s(
        'হিসাব: Adhan, $_calculationMethodLabel পদ্ধতি, $_asrMethodLabel আসর, বাংলাদেশ সময় (UTC+৬)।',
        'Calculation: Adhan, $_calculationMethodLabel, $_asrMethodLabel Asr, Bangladesh time (UTC+6).',
      ),
    ].join('\n');
    await SharePlus.instance.share(ShareParams(text: shareText));
  }

  Future<void> _showReferences(String title, List<String> references) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: _surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder:
          (_) => SafeArea(
            child: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: noorIvory,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 14),
                    for (final reference in references)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 11),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.menu_book_outlined,
                              size: 17,
                              color: _accent,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                reference,
                                style: const TextStyle(
                                  color: _muted,
                                  height: 1.5,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 4),
                    Text(
                      _s(
                        'দেখানো অতিরিক্ত মিনিটগুলো গণনাভিত্তিক আনুমানিক সীমা। স্থানীয় মসজিদের নির্ভরযোগ্য সময়সূচির সঙ্গে মিলিয়ে নিন।',
                        'These minute buffers are estimates. Compare with your local mosque’s timetable.',
                      ),
                      style: TextStyle(
                        color: noorIvory,
                        height: 1.5,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
    );
  }

  Widget _referenceButton(String title, List<String> references) {
    return TextButton(
      onPressed: () => _showReferences(title, references),
      style: TextButton.styleFrom(
        foregroundColor: _accent,
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
        minimumSize: Size.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      child: Text(
        _s('রেফারেন্স দেখুন', 'Sources'),
        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
      ),
    );
  }

  Widget _sectionCard({
    required String title,
    required Widget child,
    List<String>? references,
    bool danger = false,
  }) {
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF104333), Color(0xFF093327)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: danger ? const Color(0xFF81524D) : const Color(0xFF64805A),
        ),
      ),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                danger ? Icons.info_outline_rounded : Icons.schedule_rounded,
                color: danger ? _danger : noorGold,
                size: 18,
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    color: danger ? _danger : noorGold,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              if (references != null) _referenceButton(title, references),
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }

  Widget _detailLine(String text, Color color) {
    return Padding(
      padding: const EdgeInsets.only(top: 5),
      child: Row(
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 7),
          Flexible(
            child: Text(text, style: TextStyle(color: color, fontSize: 11.5)),
          ),
        ],
      ),
    );
  }

  Widget _prayerRow(
    String title,
    DateTime time, {
    Key? timeKey,
    IconData icon = Icons.schedule_rounded,
    String? firstDetail,
    Color firstColor = _muted,
    String? secondDetail,
    Color secondColor = _muted,
    String? thirdDetail,
    Color thirdColor = _muted,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  color: const Color(0xFF1B5743),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFF40876D)),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(7),
                  child: Icon(icon, color: noorGold, size: 17),
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: noorIvory,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Text(
                _time(time),
                key: timeKey,
                textAlign: TextAlign.end,
                style: const TextStyle(
                  color: noorGold,
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          if (firstDetail != null ||
              secondDetail != null ||
              thirdDetail != null)
            Padding(
              padding: const EdgeInsetsDirectional.only(start: 42),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (firstDetail != null) _detailLine(firstDetail, firstColor),
                  if (secondDetail != null)
                    _detailLine(secondDetail, secondColor),
                  if (thirdDetail != null) _detailLine(thirdDetail, thirdColor),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _rangeRow(
    String title,
    String value, {
    String? subtitle,
    IconData? icon,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        children: [
          if (icon != null) ...[
            Icon(icon, size: 19, color: _accent),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: noorIvory,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: const TextStyle(color: _muted, fontSize: 11),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(
                color: noorIvory,
                fontSize: 14,
                fontWeight: FontWeight.w800,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _forbiddenTile(String title, DateTime start, DateTime end) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 12),
        decoration: BoxDecoration(
          color: _dangerSurface,
          borderRadius: BorderRadius.circular(13),
        ),
        child: Column(
          children: [
            Text(
              title,
              style: const TextStyle(
                color: _danger,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _range(start, end),
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: noorIvory,
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _jumpMonth(int delta) {
    final first = DateTime(_selectedDate.year, _selectedDate.month + delta);
    final day = _selectedDate.day.clamp(
      1,
      DateUtils.getDaysInMonth(first.year, first.month),
    );
    setState(() => _selectedDate = DateTime(first.year, first.month, day));
  }

  Widget _dateHeader(_District district, DateTime date) {
    final bangla = BanglaDate.fromDateTime(date);
    final hijri = HijriDateTime.fromGregorian(
      date,
    ).add(Duration(days: _hijriOffset));
    final banglaLabel =
        '${_digits(bangla.dayInt)} ${_bn ? bangla.monthName : _enBangla[bangla.monthInt - 1]} ${_digits(bangla.yearInt)}';
    final hijriLabel =
        '${_digits(hijri.day)} ${(_bn ? _hijriMonths : _enHijri)[hijri.month - 1]} ${_digits(hijri.year)}';
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(21),
        border: Border.all(color: const Color(0xFF8C7541)),
        color: _surface,
        image: const DecorationImage(
          image: AssetImage('assets/images/noor_emerald_mosque.webp'),
          fit: BoxFit.cover,
          alignment: Alignment.centerRight,
          colorFilter: ColorFilter.mode(Color(0xAA062D23), BlendMode.srcOver),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: const Icon(
                    Icons.calendar_today_outlined,
                    color: noorGold,
                    size: 18,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _s('নির্বাচিত তারিখ', 'Selected date'),
                        style: const TextStyle(
                          color: _muted,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        _gregorianLabel(date),
                        key: const Key('calendar_selected_date_label'),
                        style: const TextStyle(
                          color: noorGold,
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 5),
            Wrap(
              spacing: 11,
              runSpacing: 3,
              children: [
                Text(
                  banglaLabel,
                  style: const TextStyle(color: noorIvory, fontSize: 12),
                ),
                Text(
                  hijriLabel,
                  style: const TextStyle(color: _muted, fontSize: 12),
                ),
              ],
            ),
            const SizedBox(height: 4),
            HijriMoonSightingNote(
              key: const Key('calendar_hijri_moon_sighting'),
              bengali: _bn,
            ),
            const SizedBox(height: 5),
            const Divider(height: 1, color: _divider),
            Row(
              children: [
                Expanded(
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: OutlinedButton.icon(
                      key: const Key('calendar_select_district'),
                      onPressed: _openDistrictPicker,
                      icon: const Icon(Icons.location_on_outlined, size: 16),
                      label: Text(
                        _districtName(district),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: noorGold,
                        side: const BorderSide(color: Color(0xFF97804D)),
                        padding: const EdgeInsets.symmetric(horizontal: 9),
                        minimumSize: const Size(44, 44),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                TextButton.icon(
                  key: const Key('calendar_today'),
                  onPressed:
                      () => setState(
                        () =>
                            _selectedDate = bangladeshCalendarDate(
                              DateTime.now(),
                            ),
                      ),
                  icon: const Icon(Icons.today_outlined, size: 16),
                  style: TextButton.styleFrom(
                    foregroundColor: noorIvory,
                    padding: const EdgeInsets.symmetric(horizontal: 7),
                    minimumSize: const Size(44, 44),
                  ),
                  label: Text(_todayLabel),
                ),
                IconButton(
                  key: const Key('calendar_open_date_picker'),
                  tooltip: _s('তারিখ নির্বাচন করুন', 'Choose date'),
                  onPressed: _openDatePicker,
                  icon: const Icon(
                    Icons.event_available_outlined,
                    color: noorGold,
                    size: 20,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _dayButton(DateTime day, {bool inMonth = true}) {
    final selected = DateUtils.isSameDay(day, _selectedDate);
    final today = DateUtils.isSameDay(
      day,
      bangladeshCalendarDate(DateTime.now()),
    );
    final dayKey = 'calendar_weekday_${day.year}_${day.month}_${day.day}';
    return Semantics(
      label:
          today
              ? '${_gregorianLabel(day)}, $_todayLabel'
              : _gregorianLabel(day),
      selected: selected,
      button: true,
      excludeSemantics: true,
      onTap: () => setState(() => _selectedDate = _dateOnly(day)),
      child: InkWell(
        key: Key(dayKey),
        borderRadius: BorderRadius.circular(10),
        onTap: () => setState(() => _selectedDate = _dateOnly(day)),
        child: Container(
          constraints: const BoxConstraints(minHeight: 44),
          padding: const EdgeInsets.only(bottom: 2),
          margin: const EdgeInsets.symmetric(horizontal: 2, vertical: 1),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            color: selected ? noorGold : Colors.transparent,
            border:
                today && !selected
                    ? Border.all(color: const Color(0xFF84C9AF))
                    : null,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _digits(day.day),
                style: TextStyle(
                  color:
                      selected
                          ? noorEmerald
                          : inMonth
                          ? noorIvory
                          : _muted,
                  fontWeight: selected ? FontWeight.w900 : FontWeight.w600,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 2),
              DecoratedBox(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color:
                      today
                          ? (selected ? noorEmerald : const Color(0xFF9EE9CB))
                          : Colors.transparent,
                ),
                child: const SizedBox.square(dimension: 4),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _dateNavigator(DateTime date) {
    final monthStart = DateTime(date.year, date.month);
    final start = _monthOpen ? monthStart : date;
    final first = start.subtract(Duration(days: (start.weekday + 2) % 7));
    final rowCount =
        !_monthOpen
            ? 1
            : ((monthStart.difference(first).inDays +
                        DateUtils.getDaysInMonth(date.year, date.month)) /
                    7)
                .ceil();
    return Material(
      borderRadius: BorderRadius.circular(18),
      color: _surface,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(6, 0, 6, 5),
        child: Column(
          children: [
            Row(
              children: [
                IconButton(
                  key: const Key('calendar_prev_month'),
                  tooltip: _s('আগের মাস', 'Previous month'),
                  onPressed: () => _jumpMonth(-1),
                  icon: const Icon(Icons.chevron_left_rounded, color: noorGold),
                ),
                Expanded(
                  child: TextButton(
                    key: const Key('calendar_month_toggle'),
                    onPressed: () => setState(() => _monthOpen = !_monthOpen),
                    style: TextButton.styleFrom(foregroundColor: noorGold),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Flexible(
                          child: Text(
                            _monthLabel(date),
                            textAlign: TextAlign.center,
                          ),
                        ),
                        Icon(
                          _monthOpen ? Icons.expand_less : Icons.expand_more,
                          size: 17,
                        ),
                      ],
                    ),
                  ),
                ),
                IconButton(
                  key: const Key('calendar_next_month'),
                  tooltip: _s('পরের মাস', 'Next month'),
                  onPressed: () => _jumpMonth(1),
                  icon: const Icon(
                    Icons.chevron_right_rounded,
                    color: noorGold,
                  ),
                ),
              ],
            ),
            Container(
              padding: const EdgeInsets.symmetric(vertical: 5),
              decoration: BoxDecoration(
                color: const Color(0xFF1B5743),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  for (var index = 0; index < 7; index++)
                    Expanded(
                      key: ValueKey('calendar_weekday_heading_$index'),
                      child: Text(
                        (_bn ? _weekdays : _enDays)[(index + 4) % 7],
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: noorIvory,
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            for (var row = 0; row < rowCount; row++)
              Row(
                children: [
                  for (var index = 0; index < 7; index++)
                    Expanded(
                      child: _dayButton(
                        DateTime(
                          first.year,
                          first.month,
                          first.day + row * 7 + index,
                        ),
                        inMonth:
                            DateTime(
                              first.year,
                              first.month,
                              first.day + row * 7 + index,
                            ).month ==
                            date.month,
                      ),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _calendarBody(_District district) {
    final date = _selectedDate;
    final prayers = _calculate(district, date);
    final tomorrow = _calculate(district, date.add(const Duration(days: 1)));
    final night = tomorrow.fajr.difference(prayers.maghrib);
    final lastThirdStart = DailyPrayerTimes.tahajjudStart(
      prayers.maghrib,
      tomorrow.fajr,
    );
    final firstThirdEnd = prayers.maghrib.add(
      Duration(seconds: (night.inSeconds / 3).round()),
    );
    final islamicMidnight = DailyPrayerTimes.ishaEndTime(
      prayers.maghrib,
      tomorrow.fajr,
    );
    final duhaStart = DailyPrayerTimes.duhaStart(prayers.sunrise);
    final zenithStart = prayers.dhuhr.subtract(const Duration(minutes: 10));
    final sunriseEnd = prayers.sunrise.add(const Duration(minutes: 15));
    final sunsetStart = prayers.maghrib.subtract(const Duration(minutes: 15));

    final horizontalPadding = ((MediaQuery.sizeOf(context).width - 680) / 2)
        .clamp(16.0, double.infinity);
    return ListView(
      key: const Key('prayer_calendar_scroll_view'),
      padding: EdgeInsets.fromLTRB(horizontalPadding, 8, horizontalPadding, 28),
      children: [
        _dateHeader(district, date),
        const SizedBox(height: 7),
        _dateNavigator(date),
        const SizedBox(height: 12),
        _sectionCard(
          title: _s('সালাতের সময়', 'Prayer times'),
          references: [
            _s('আল-কুরআন, সূরা আল-ইসরা ১৭:৭৮।', 'Quran, Surah Al-Isra 17:78.'),
            _s(
              'সহিহ মুসলিম ৬১২a: ইশার সময় রাতের অর্ধেক পর্যন্ত।',
              'Sahih Muslim 612a: Isha time lasts until the middle of the night.',
            ),
            _s(
              'আসর গণনার সেটিং: $_asrMethodLabel।',
              'Asr calculation setting: $_asrMethodLabel.',
            ),
          ],
          child: Column(
            children: [
              _prayerRow(
                _s('ফজর', 'Fajr'),
                prayers.fajr,
                timeKey: const Key('calendar_fajr_time'),
                icon: Icons.wb_twilight,
                firstDetail:
                    _s('ফজরের শেষ সময় (সূর্যোদয়): ', 'Fajr ends (sunrise): ') +
                    _time(prayers.sunrise),
                firstColor: _accent,
              ),
              const Divider(height: 1, color: _divider),
              _prayerRow(
                _s('যুহর', 'Dhuhr'),
                prayers.dhuhr,
                timeKey: const Key('calendar_dhuhr_time'),
                icon: Icons.wb_sunny_rounded,
              ),
              const Divider(height: 1, color: _divider),
              _prayerRow(
                _s('আসর', 'Asr'),
                prayers.asr,
                icon: Icons.light_mode_outlined,
                timeKey: const Key('calendar_asr_time'),
                firstDetail:
                    _s('মাকরূহ: ', 'Makruh starts: ') + _time(sunsetStart),
                firstColor: _danger,
              ),
              const Divider(height: 1, color: _divider),
              _prayerRow(
                _s('মাগরিব', 'Maghrib'),
                prayers.maghrib,
                timeKey: const Key('calendar_maghrib_time'),
                icon: Icons.wb_twilight,
              ),
              const Divider(height: 1, color: _divider),
              _prayerRow(
                _s('ইশা', 'Isha'),
                prayers.isha,
                timeKey: const Key('calendar_isha_time'),
                icon: Icons.nights_stay_rounded,
                firstDetail:
                    _s('উত্তম সময়ের শেষ: ', 'Preferred time ends: ') +
                    _time(firstThirdEnd),
                firstColor: _accent,
                secondDetail:
                    _s(
                      'ইশার শেষ সময় (রাতের অর্ধেক): ',
                      'Isha ends (middle of night): ',
                    ) +
                    _time(islamicMidnight),
                secondColor: const Color(0xFFFFC857),
              ),
            ],
          ),
        ),
        const SizedBox(height: 13),
        _sectionCard(
          title: _s('নফল সালাতের সময়', 'Voluntary prayers'),
          references: [
            _s(
              'দুহা সালাত: সহিহ মুসলিম ৭১৯d।',
              'Duha prayer: Sahih Muslim 719d.',
            ),
            _s(
              'রাতের শেষ তৃতীয়াংশ: সহিহ আল-বুখারি ১১৪৫।',
              'Last third of the night: Sahih al-Bukhari 1145.',
            ),
            _s(
              'তাহাজ্জুদের শেষ তৃতীয়াংশ মাগরিব থেকে পরদিন ফজর পর্যন্ত রাতের দৈর্ঘ্য ধরে গণনা করা হয়েছে।',
              'The last third is calculated from Maghrib until the next Fajr.',
            ),
          ],
          child: Column(
            children: [
              _rangeRow(
                _s('দুহা', 'Duha'),
                _range(duhaStart, zenithStart),
                subtitle: _s(
                  'সূর্যোদয়ের ১৫ মিনিট পর থেকে জাওয়ালের আগ পর্যন্ত',
                  'From 15 minutes after sunrise until zenith',
                ),
                icon: Icons.wb_sunny_outlined,
              ),
              const Divider(height: 1, color: _divider),
              _rangeRow(
                _s('জাওয়াল শুরু', 'Zenith begins'),
                _time(zenithStart),
                subtitle: _s(
                  'যুহরের আনুমানিক ১০ মিনিট আগে',
                  'About 10 minutes before Dhuhr',
                ),
                icon: Icons.wb_twilight,
              ),
              const Divider(height: 1, color: _divider),
              _rangeRow(
                _s('আওয়াবিন', 'Awwabin'),
                _range(prayers.maghrib, prayers.isha),
                subtitle: _s(
                  'মাগরিবের পর থেকে ইশার আগে',
                  'After Maghrib until Isha',
                ),
                icon: Icons.nightlight_outlined,
              ),
              const Divider(height: 1, color: _divider),
              _rangeRow(
                _s('তাহাজ্জুদ', 'Tahajjud'),
                _range(prayers.isha, tomorrow.fajr),
                subtitle: _s(
                  'ইশার পর থেকে পরদিন ফজর পর্যন্ত',
                  'After Isha until next Fajr',
                ),
                icon: Icons.nights_stay_outlined,
              ),
              Padding(
                padding: const EdgeInsets.only(left: 29, top: 1),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: _detailLine(
                    _s(
                          'রাতের শেষ ১/৩ শুরু: ',
                          'Last third of the night starts: ',
                        ) +
                        _time(lastThirdStart),
                    _accent,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 13),
        _sectionCard(
          title: _s('সালাতের নিষিদ্ধ সময়', 'Times to avoid prayer'),
          danger: true,
          references: [
            _s(
              'সহিহ মুসলিম ৮৩১: সূর্যোদয়, সূর্য ঠিক মাথার ওপর থাকা এবং সূর্যাস্তের সময় সালাত থেকে বিরত থাকার বর্ণনা।',
              'Sahih Muslim 831: Do not pray while the sun rises, when it is at its highest, or while it sets.',
            ),
            _s(
              'অ্যাপে সকাল ও সন্ধ্যার জন্য ১৫ মিনিট এবং জাওয়ালের জন্য ১০ মিনিটের সতর্কতামূলক সময় দেখানো হয়। এগুলো ব্যবহারিক আনুমানিক সীমা।',
              'The app shows an estimated 15-minute buffer at sunrise and sunset, and 10 minutes at midday.',
            ),
          ],
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _s(
                  'এই সময়গুলোতে সালাত আদায় নিষিদ্ধ (ব্যতিক্রম: সূর্যাস্তকালীন একই দিনের আসর সালাত)',
                  'Avoid prayer during these periods. The same day’s Asr at sunset is an exception.',
                ),
                style: TextStyle(color: _muted, fontSize: 11.5, height: 1.5),
              ),
              const SizedBox(height: 13),
              Row(
                children: [
                  _forbiddenTile(
                    _s('সকাল', 'Morning'),
                    prayers.sunrise,
                    sunriseEnd,
                  ),
                  const SizedBox(width: 7),
                  _forbiddenTile(
                    _s('দুপুর', 'Midday'),
                    zenithStart,
                    prayers.dhuhr,
                  ),
                  const SizedBox(width: 7),
                  _forbiddenTile(
                    _s('সন্ধ্যা', 'Evening'),
                    sunsetStart,
                    prayers.maghrib,
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 13),
        _sectionCard(
          title: _s('সাওমের সময়সূচী', 'Fasting times'),
          references: [
            _s(
              'আল-কুরআন, সূরা আল-বাকারা ২:১৮৭: সুবহে সাদিক থেকে রাত পর্যন্ত সাওমের সময়সীমা।',
              'Quran, Surah Al-Baqarah 2:187: Fasting runs from true dawn until nightfall.',
            ),
            _s(
              'সাহরি শেষের সময় ফজরের শুরু এবং ইফতারের সময় মাগরিবের শুরু ধরে দেখানো হয়েছে।',
              'Suhoor ends at the start of Fajr, and Iftar begins at Maghrib.',
            ),
          ],
          child: Column(
            children: [
              _rangeRow(
                _s('সাহরি শেষ', 'Suhoor ends'),
                _time(prayers.fajr),
                subtitle: _s('ফজরের শুরু', 'Start of Fajr'),
                icon: Icons.restaurant_outlined,
              ),
              const Divider(height: 1, color: _divider),
              _rangeRow(
                _s('ইফতার', 'Iftar'),
                _time(prayers.maghrib),
                subtitle: _s('মাগরিবের শুরু', 'Start of Maghrib'),
                icon: Icons.ramen_dining_outlined,
              ),
            ],
          ),
        ),
        const SizedBox(height: 13),
        _sectionCard(
          title: _s('সূর্যোদয় ও সূর্যাস্ত', 'Sunrise and sunset'),
          references: [
            _s(
              'সূর্যোদয় ও সূর্যাস্তের সময় নির্বাচিত স্থান, তারিখ ও জ্যোতির্বৈজ্ঞানিক হিসাব থেকে নির্ণয় করা হয়।',
              'Sunrise and sunset times use the selected location, date and astronomical calculations.',
            ),
          ],
          child: Column(
            children: [
              _rangeRow(
                _s('সূর্যোদয়', 'Sunrise'),
                _time(prayers.sunrise),
                icon: Icons.wb_sunny_outlined,
              ),
              const Divider(height: 1, color: _divider),
              _rangeRow(
                _s('সূর্যাস্ত', 'Sunset'),
                _time(prayers.maghrib),
                icon: Icons.wb_twilight,
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Text(
          _s(
            'হিসাবের পদ্ধতি: Adhan • $_calculationMethodLabel • $_asrMethodLabel • বাংলাদেশ সময় (UTC+৬)। স্থানীয় মসজিদের সময়সূচির সঙ্গে মিলিয়ে নিন।',
            'Calculation: Adhan • $_calculationMethodLabel • $_asrMethodLabel • Bangladesh time (UTC+6). Check with your local mosque.',
          ),
          key: const Key('calendar_calculation_method_note'),
          textAlign: TextAlign.center,
          style: TextStyle(color: _muted, fontSize: 10.5, height: 1.5),
        ),
        const SizedBox(height: 12),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _background,
      appBar: noorMasthead(
        title: _s('ক্যালেন্ডার', 'Calendar'),
        actions: [
          PopupMenuButton<int>(
            key: const Key('calendar_hijri_adjustment'),
            tooltip: _s('হিজরি তারিখ সমন্বয়', 'Adjust Hijri date'),
            initialValue: _hijriOffset,
            onSelected: _setHijriOffset,
            icon: const Icon(
              Icons.event_available_outlined,
              color: _accent,
              size: 21,
            ),
            itemBuilder:
                (context) => [
                  PopupMenuItem(
                    value: -1,
                    child: Text(_s('১ দিন পিছিয়ে', 'One day earlier')),
                  ),
                  PopupMenuItem(
                    value: 0,
                    child: Text(_s('কোনো পরিবর্তন নয়', 'No adjustment')),
                  ),
                  PopupMenuItem(
                    value: 1,
                    child: Text(_s('১ দিন এগিয়ে', 'One day later')),
                  ),
                ],
          ),
          IconButton(
            tooltip: _s('সময়সূচী শেয়ার করুন', 'Share schedule'),
            onPressed:
                _preferencesLoaded
                    ? () async {
                      final districts = await _districtsFuture;
                      final district = districts.firstWhere(
                        (item) => item.id == _districtId,
                        orElse: () => districts.first,
                      );
                      final times = _calculate(district, _selectedDate);
                      final tomorrow = _calculate(
                        district,
                        _selectedDate.add(const Duration(days: 1)),
                      );
                      await _shareSchedule(district, times, tomorrow);
                    }
                    : null,
            icon: const Icon(Icons.share_outlined, color: _accent, size: 21),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: FutureBuilder<List<_District>>(
        future: _districtsFuture,
        builder: (context, snapshot) {
          if (!_preferencesLoaded ||
              snapshot.connectionState != ConnectionState.done) {
            return const Center(
              child: CircularProgressIndicator(color: _accent),
            );
          }
          if (snapshot.hasError || !snapshot.hasData) {
            return Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  _s(
                    'জেলার তথ্য লোড করা যায়নি। আবার চেষ্টা করুন।',
                    'Could not load districts. Try again.',
                  ),
                  textAlign: TextAlign.center,
                  style: TextStyle(color: noorIvory),
                ),
              ),
            );
          }
          final districts = snapshot.data!;
          final district = districts.firstWhere(
            (item) => item.id == _districtId,
            orElse: () => districts.first,
          );
          return _calendarBody(district);
        },
      ),
    );
  }
}

class _BengaliDatePickerDialog extends StatefulWidget {
  final DateTime initialDate;
  final bool bangla;
  final int firstYear;
  final int lastYear;

  const _BengaliDatePickerDialog({
    required this.initialDate,
    required this.bangla,
    required this.firstYear,
    required this.lastYear,
  });

  @override
  State<_BengaliDatePickerDialog> createState() =>
      _BengaliDatePickerDialogState();
}

class _BengaliDatePickerDialogState extends State<_BengaliDatePickerDialog> {
  static const _months = [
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

  String _s(String bn, String en) => widget.bangla ? bn : en;
  String _digits(Object value) =>
      widget.bangla ? toBanglaDigits(value) : value.toString();

  late int _year;
  late int _month;
  late int _day;
  late FixedExtentScrollController _monthController;
  late FixedExtentScrollController _dayController;
  late FixedExtentScrollController _yearController;

  int get _daysInMonth => DateUtils.getDaysInMonth(_year, _month);

  @override
  void initState() {
    super.initState();
    final initial = widget.initialDate;
    _year = initial.year.clamp(widget.firstYear, widget.lastYear).toInt();
    _month = initial.month;
    _day =
        initial.day.clamp(1, DateUtils.getDaysInMonth(_year, _month)).toInt();
    _monthController = FixedExtentScrollController(initialItem: _month - 1);
    _dayController = FixedExtentScrollController(initialItem: _day - 1);
    _yearController = FixedExtentScrollController(
      initialItem: _year - widget.firstYear,
    );
  }

  @override
  void dispose() {
    _monthController.dispose();
    _dayController.dispose();
    _yearController.dispose();
    super.dispose();
  }

  void _clampDay() {
    final nextDay = _day.clamp(1, _daysInMonth).toInt();
    if (nextDay != _day) {
      _day = nextDay;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _dayController.hasClients) {
          _dayController.jumpToItem(_day - 1);
        }
      });
    }
  }

  Widget _wheel({
    required FixedExtentScrollController controller,
    required int itemCount,
    required int selectedIndex,
    required String Function(int) label,
    required ValueChanged<int> onChanged,
  }) {
    return Expanded(
      child: ListWheelScrollView(
        controller: controller,
        itemExtent: 42,
        diameterRatio: 1.45,
        perspective: 0.003,
        physics: const FixedExtentScrollPhysics(),
        onSelectedItemChanged: onChanged,
        children: List.generate(itemCount, (index) {
          final selected = index == selectedIndex;
          return Container(
            alignment: Alignment.center,
            margin: const EdgeInsets.symmetric(horizontal: 3, vertical: 2),
            decoration: BoxDecoration(
              color:
                  selected
                      ? _accentDeep.withValues(alpha: 0.9)
                      : Colors.transparent,
              borderRadius: BorderRadius.circular(9),
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label(index),
                maxLines: 1,
                style: TextStyle(
                  color: selected ? noorIvory : _muted,
                  fontSize: selected ? 14 : 13,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  void _chooseToday() {
    Navigator.of(context).pop(bangladeshCalendarDate(DateTime.now()));
  }

  @override
  Widget build(BuildContext context) {
    _clampDay();
    final yearCount = widget.lastYear - widget.firstYear + 1;
    return Dialog(
      backgroundColor: _surface,
      insetPadding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    _s('তারিখ নির্বাচন করুন', 'Choose date'),
                    style: TextStyle(
                      color: noorIvory,
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: _chooseToday,
                  style: TextButton.styleFrom(
                    backgroundColor: _accentDeep,
                    foregroundColor: noorIvory,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 13,
                      vertical: 5,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    shape: const StadiumBorder(),
                  ),
                  child: Text(
                    _s('আজ', 'Today'),
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                for (final label in [
                  _s('মাস', 'Month'),
                  _s('দিন', 'Day'),
                  _s('বছর', 'Year'),
                ])
                  Expanded(
                    child: Text(
                      label,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: _muted,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                  ),
              ],
            ),
            SizedBox(
              height: 176,
              child: Row(
                children: [
                  _wheel(
                    controller: _monthController,
                    itemCount: 12,
                    selectedIndex: _month - 1,
                    label:
                        (index) =>
                            (widget.bangla
                                ? _months
                                : _PrayerCalendarScreenState._enMonths)[index],
                    onChanged:
                        (index) => setState(() {
                          _month = index + 1;
                          _clampDay();
                        }),
                  ),
                  _wheel(
                    controller: _dayController,
                    itemCount: _daysInMonth,
                    selectedIndex: _day - 1,
                    label:
                        (index) =>
                            _digits((index + 1).toString().padLeft(2, '0')),
                    onChanged: (index) => setState(() => _day = index + 1),
                  ),
                  _wheel(
                    controller: _yearController,
                    itemCount: yearCount,
                    selectedIndex: _year - widget.firstYear,
                    label: (index) => _digits(widget.firstYear + index),
                    onChanged:
                        (index) => setState(() {
                          _year = widget.firstYear + index;
                          _clampDay();
                        }),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            OverflowBar(
              alignment: MainAxisAlignment.spaceBetween,
              overflowAlignment: OverflowBarAlignment.end,
              overflowSpacing: 4,
              children: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: TextButton.styleFrom(foregroundColor: _muted),
                  child: Text(_s('বাতিল', 'Cancel')),
                ),
                FilledButton(
                  onPressed:
                      () => Navigator.of(
                        context,
                      ).pop(DateTime(_year, _month, _day)),
                  style: FilledButton.styleFrom(
                    backgroundColor: _accent,
                    foregroundColor: _background,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 11,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(13),
                    ),
                  ),
                  child: Text(
                    _s('ঠিক আছে', 'Apply'),
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
