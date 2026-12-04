import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:bangla_utilities/bangla_utilities.dart';
import 'package:hijri_date_time/hijri_date_time.dart';

import '../../../core/localization/app_strings.dart';
import '../../../core/localization/bn_digits.dart';
import '../../../core/navigation/navigation_provider.dart';
import '../../../core/services/prefs.dart';
import '../../../core/services/noor_notification_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_surface_styles.dart';
import '../../../core/time/bangladesh_clock.dart';
import '../../calendar/screens/prayer_calendar_screen.dart';
import '../../hadith/providers/hadith_provider.dart';
import '../../hadith/screens/hadith_dua_screen.dart';
import '../../settings/providers/settings_provider.dart';
import '../../settings/screens/ibadah_tools_screen.dart';
import '../../tasbih/screens/tasbih_screen.dart';
import '../../tools/screens/ruqyah_screen.dart';
import '../../quran/screens/short_surahs_screen.dart';
import '../services/daily_hadith_index.dart';
import '../services/prayer_calculator.dart';

class HomeCity {
  final String id;
  final String nameBn;
  final String nameEn;
  final double lat;
  final double lng;

  const HomeCity({
    required this.id,
    required this.nameBn,
    required this.nameEn,
    required this.lat,
    required this.lng,
  });

  factory HomeCity.fromJson(Map<String, dynamic> json) => HomeCity(
        id: json['id'] as String,
        nameBn: json['name_bn'] as String,
        nameEn: json['name_en'] as String,
        lat: (json['lat'] as num).toDouble(),
        lng: (json['lng'] as num).toDouble(),
      );

  String name(String lang) => lang == 'bn' ? nameBn : nameEn;
}

final homeCitiesProvider = FutureProvider<List<HomeCity>>((ref) async {
  final raw = await rootBundle.loadString('assets/data/cities_bd.json');
  final data = jsonDecode(raw) as List<dynamic>;
  final cities = data
      .map((item) => HomeCity.fromJson(item as Map<String, dynamic>))
      .toList();
  if (cities.isEmpty) {
    throw const FormatException('The Bangladesh city list is empty.');
  }
  return cities;
});

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  String _cityId = 'dhaka';
  bool _hanafi = true;
  PrayerCalculation _method = PrayerCalculation.karachi;
  int _hijriOffset = 0;
  late DateTime _now;
  Timer? _clock;
  Timer? _prayerSlideTimer;
  int _prayerSlideIndex = 0;
  String? _homePrayerOverrideDateKey;
  Set<String>? _homePrayerDoneOverride;
  Future<void> _prayerWriteQueue = Future<void>.value();

  @override
  void initState() {
    super.initState();
    final clock = ref.read(appClockProvider);
    _now = bangladeshWallClock(clock());
    final prefs = ref.read(sharedPrefsProvider);
    _cityId = prefs.getString('home_city') ?? 'dhaka';
    _hanafi = prefs.getBool('home_hanafi') ?? true;
    final methodIndex = (prefs.getInt('home_calc_method') ?? 0)
        .clamp(0, PrayerCalculation.values.length - 1).toInt();
    _method = PrayerCalculation.values[methodIndex];
    _hijriOffset = (prefs.getInt('hijri_offset') ?? 0).clamp(-1, 1).toInt();
    _clock = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _now = bangladeshWallClock(clock()));
    });
    _prayerSlideTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (mounted) {
        setState(() => _prayerSlideIndex = (_prayerSlideIndex + 1) % 4);
      }
    });
  }

  @override
  void dispose() {
    _clock?.cancel();
    _prayerSlideTimer?.cancel();
    super.dispose();
  }

  Future<void> _saveCity(String value) async {
    setState(() => _cityId = value);
    final prefs = ref.read(sharedPrefsProvider);
    await prefs.setString('home_city', value);
    await NoorNotificationService.instance.syncFromPreferences(prefs);
  }

  Future<void> _saveAsr(bool value) async {
    setState(() => _hanafi = value);
    final prefs = ref.read(sharedPrefsProvider);
    await prefs.setBool('home_hanafi', value);
    await NoorNotificationService.instance.syncFromPreferences(prefs);
  }

  Future<void> _saveMethod(PrayerCalculation value) async {
    setState(() => _method = value);
    final prefs = ref.read(sharedPrefsProvider);
    await prefs.setInt('home_calc_method', value.index);
    await NoorNotificationService.instance.syncFromPreferences(prefs);
  }

  Future<void> _togglePrayerFromHome(
    String key,
    Set<String> current,
    String dateKey,
  ) async {
    final base = _homePrayerOverrideDateKey == dateKey
        ? (_homePrayerDoneOverride ?? current)
        : current;
    final next = Set<String>.from(base);
    if (!next.add(key)) next.remove(key);

    setState(() {
      _homePrayerOverrideDateKey = dateKey;
      _homePrayerDoneOverride = next;
    });

    final prefs = ref.read(sharedPrefsProvider);
    final write = _prayerWriteQueue
        .catchError((_) {})
        .then<void>((_) async {
          await prefs.setStringList(
            'prayer_tracker_$dateKey',
            next.toList(),
          );
        });
    _prayerWriteQueue = write;

    try {
      await write;
    } catch (_) {
      // Keep the optimistic state visible if the local write temporarily fails.
      return;
    }

    if (mounted &&
        _homePrayerOverrideDateKey == dateKey &&
        identical(_homePrayerDoneOverride, next)) {
      setState(() {
        _homePrayerOverrideDateKey = null;
        _homePrayerDoneOverride = null;
      });
    }
  }

  String _clockTime(DateTime value, AppStrings s) {
    final hourValue = value.hour % 12 == 0 ? 12 : value.hour % 12;
    final hour = hourValue.toString().padLeft(2, '0');
    final minute = value.minute.toString().padLeft(2, '0');
    return s.digits('$hour:$minute');
  }

  String _countdown(Duration duration, AppStrings s) {
    if (duration.isNegative) duration = Duration.zero;
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60);
    final seconds = duration.inSeconds.remainder(60);
    return '${s.digits(hours.toString().padLeft(2, '0'))}:${s.digits(minutes.toString().padLeft(2, '0'))}:${s.digits(seconds.toString().padLeft(2, '0'))}';
  }

  Future<void> _openPrayerCalendar(BuildContext context) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => const PrayerCalendarScreen(),
      ),
    );
    if (!mounted) return;
    final prefs = ref.read(sharedPrefsProvider);
    final savedCity = prefs.getString('home_city') ?? 'dhaka';
    final savedHanafi = prefs.getBool('home_hanafi') ?? true;
    final savedMethodIndex = (prefs.getInt('home_calc_method') ?? 0)
        .clamp(0, PrayerCalculation.values.length - 1)
        .toInt();
    final savedHijriOffset =
        (prefs.getInt('hijri_offset') ?? 0).clamp(-1, 1).toInt();
    if (savedCity != _cityId ||
        savedHanafi != _hanafi ||
        PrayerCalculation.values[savedMethodIndex] != _method ||
        savedHijriOffset != _hijriOffset) {
      setState(() {
        _cityId = savedCity;
        _hanafi = savedHanafi;
        _method = PrayerCalculation.values[savedMethodIndex];
        _hijriOffset = savedHijriOffset;
      });
    }
  }

  Future<void> _openTool(BuildContext context, Widget screen) async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => screen),
    );
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<int>(homeCityRevisionProvider, (previous, next) {
      final selected = ref.read(sharedPrefsProvider).getString('home_city') ?? 'dhaka';
      if (mounted && selected != _cityId) setState(() => _cityId = selected);
    });
    final s = ref.watch(stringsProvider);
    final lang = s.lang;
    final citiesAsync = ref.watch(homeCitiesProvider);
    final hadithAsync = ref.watch(hadithListProvider);
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        systemNavigationBarColor: AppColors.bottomSurface,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
      child: Scaffold(
        backgroundColor: AppColors.middleSurface,
        body: citiesAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stack) => Center(
            child: Text(s.t('prayer_error'),
                style: const TextStyle(color: AppColors.primaryText)),
          ),
          data: (cities) {
            final colorScheme = Theme.of(context).colorScheme;
            final city = cities.firstWhere(
              (item) => item.id == _cityId,
              orElse: () => cities.first,
            );
            final prayers = DailyPrayerTimes.calculate(
              latitude: city.lat,
              longitude: city.lng,
              date: _now,
              hanafi: _hanafi,
              method: _method,
            );
            final todayEntries = prayers.entries();
            final tomorrow = DailyPrayerTimes.calculate(
              latitude: city.lat,
              longitude: city.lng,
              date: _now.add(const Duration(days: 1)),
              hanafi: _hanafi,
              method: _method,
            );
            final yesterday = DailyPrayerTimes.calculate(
              latitude: city.lat,
              longitude: city.lng,
              date: _now.subtract(const Duration(days: 1)),
              hanafi: _hanafi,
              method: _method,
            );
            final countdownPlan = PrayerCountdownPlan.calculate(
              now: _now,
              yesterday: yesterday,
              today: prayers,
              tomorrow: tomorrow,
            );
            final displayedCountdown =
                countdownPlan.items[_prayerSlideIndex % countdownPlan.items.length];
            final nextName = s.t(displayedCountdown.nameKey);
            final remaining = displayedCountdown.target.difference(_now);
            final countdownProgress = (1 -
                    remaining.inSeconds / const Duration(days: 1).inSeconds)
                .clamp(0.0, 1.0)
                .toDouble();

            final bangladeshDate = DateTime(
              _now.year, _now.month, _now.day,
            );
            final banglaDate = BanglaDate.fromDateTime(bangladeshDate);
            const banglaMonthsEn = [
              'Boishakh', 'Joishtho', 'Asharh', 'Shrabon', 'Bhadro', 'Ashwin',
              'Kartik', 'Ogrohayon', 'Poush', 'Magh', 'Falgun', 'Choitro'
            ];

            const gregorianMonthsBn = [
              'জানুয়ারি', 'ফেব্রুয়ারি', 'মার্চ', 'এপ্রিল', 'মে', 'জুন',
              'জুলাই', 'আগস্ট', 'সেপ্টেম্বর', 'অক্টোবর', 'নভেম্বর', 'ডিসেম্বর'
            ];
            const gregorianMonthsEn = [
              'January', 'February', 'March', 'April', 'May', 'June',
              'July', 'August', 'September', 'October', 'November', 'December'
            ];
            const weekdaysBn = [
              'সোমবার', 'মঙ্গলবার', 'বুধবার', 'বৃহস্পতিবার',
              'শুক্রবার', 'শনিবার', 'রবিবার'
            ];
            const weekdaysEn = [
              'Monday', 'Tuesday', 'Wednesday', 'Thursday',
              'Friday', 'Saturday', 'Sunday'
            ];
            final weekdayLabel = lang == 'bn'
                ? weekdaysBn[_now.weekday - 1]
                : weekdaysEn[_now.weekday - 1];
            const hijriMonthsAr = [
              'مُحَرَّم', 'صَفَر', 'رَبِيعُ الأَوَّل', 'رَبِيعُ الآخِر',
              'جُمَادَى الأُولَى', 'جُمَادَى الآخِرَة', 'رَجَب', 'شَعْبَان',
              'رَمَضَان', 'شَوَّال', 'ذُو القَعْدَة', 'ذُو الحِجَّة'
            ];
            const hijriMonthsBn = [
              'মহররম', 'সফর', 'রবিউল আউয়াল', 'রবিউস সানি',
              'জমাদিউল আউয়াল', 'জমাদিউস সানি', 'রজব', 'শাবান',
              'রমজান', 'শাওয়াল', 'জিলকদ', 'জিলহজ'
            ];
            final hijriDate = HijriDateTime.fromGregorian(
              bangladeshDate,
            ).add(Duration(days: _hijriOffset));
            final hijriDateLabel = lang == 'bn'
                ? '${localizeDigits(hijriDate.day, 'bn')} ${hijriMonthsBn[hijriDate.month - 1]} ${localizeDigits(hijriDate.year, 'bn')} হিজরি'
                : '${hijriDate.day} ${hijriMonthsAr[hijriDate.month - 1]} ${hijriDate.year} هـ';
            final gregorianDateLabel = lang == 'bn'
                ? '${localizeDigits(_now.day, 'bn')} ${gregorianMonthsBn[_now.month - 1]} ${localizeDigits(_now.year, 'bn')}'
                : '${_now.day} ${gregorianMonthsEn[_now.month - 1]} ${_now.year}';
            final banglaDateLabel = lang == 'bn'
                ? '${s.digits(banglaDate.dayInt)} ${banglaDate.monthName} ${s.digits(banglaDate.yearInt)}'
                : '${banglaDate.dayInt} ${banglaMonthsEn[banglaDate.monthInt - 1]} ${banglaDate.yearInt}';

            final todayKey =
                '${_now.year}-${_now.month.toString().padLeft(2, '0')}-${_now.day.toString().padLeft(2, '0')}';
            final todayPrefs = ref.read(sharedPrefsProvider);
            const validPrayerKeys = {'fajr', 'dhuhr', 'asr', 'maghrib', 'isha'};
            const validDailyAmalKeys = {
              'quran',
              'morning',
              'evening',
              'charity',
              'parents',
              'istighfar',
            };
            final savedPrayerKeys = (todayPrefs
                        .getStringList('prayer_tracker_$todayKey') ??
                    [])
                .where(validPrayerKeys.contains)
                .toSet();
            final prayerDoneKeys = _homePrayerOverrideDateKey == todayKey
                ? Set<String>.from(_homePrayerDoneOverride ?? savedPrayerKeys)
                : savedPrayerKeys;
            final prayerDone = prayerDoneKeys.length;
            final dailyAmalDone = (todayPrefs
                        .getStringList('daily_amal_$todayKey') ??
                    [])
                .where(validDailyAmalKeys.contains)
                .toSet()
                .length;
            final isNarrowHome = MediaQuery.of(context).size.width < 360;
            final languageToggle = Container(
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: const Color(0x55FFFFFF),
                borderRadius: BorderRadius.circular(22),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _LanguageChoice(
                    label: 'বাংলা',
                    selected: lang == 'bn',
                    onTap: () => ref.read(settingsProvider.notifier).setLang('bn'),
                  ),
                  _LanguageChoice(
                    label: 'EN',
                    selected: lang == 'en',
                    onTap: () => ref.read(settingsProvider.notifier).setLang('en'),
                  ),
                ],
              ),
            );

            return SafeArea(
              top: false,
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  Container(
                    key: const Key('home_header_panel'),
                    decoration: AppSurfaceStyles.hero(),
                    padding: EdgeInsets.fromLTRB(
                      0,
                      MediaQuery.of(context).padding.top + 2,
                      16,
                      4,
                    ),
                    child: Column(
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            IconButton(
                              key: const Key('home_open_prayer_calendar'),
                              tooltip: 'ক্যালেন্ডার',
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints.tightFor(
                                width: 36,
                                height: 36,
                              ),
                              onPressed: () => _openPrayerCalendar(context),
                              icon: const Icon(
                                Icons.calendar_month_outlined,
                                color: AppColors.primaryText,
                                size: 27,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    weekdayLabel,
                                    key: const Key('home_weekday'),
                                    style: const TextStyle(
                                      color: AppColors.primaryText,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    gregorianDateLabel,
                                    key: const Key('home_gregorian_date'),
                                    softWrap: true,
                                    style: const TextStyle(
                                      color: AppColors.primaryText,
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    hijriDateLabel,
                                    key: const Key('home_hijri_date'),
                                    textDirection: TextDirection.rtl,
                                    softWrap: true,
                                    style: const TextStyle(
                                      color: AppColors.secondaryText,
                                      fontSize: 12,
                                    ),
                                  ),
                                  const SizedBox(height: 1),
                                  Text(
                                    banglaDateLabel,
                                    key: const Key('home_bangla_date'),
                                    softWrap: true,
                                    style: const TextStyle(
                                      color: AppColors.secondaryText,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (!isNarrowHome) ...[
                              const SizedBox(width: 8),
                              languageToggle,
                            ],
                          ],
                        ),
                        if (isNarrowHome)
                          Align(
                            alignment: Alignment.centerRight,
                            child: Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: languageToggle,
                            ),
                          ),
                        SizedBox(
                          key: const Key('next_prayer_arc'),
                          height: 122,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              Positioned.fill(
                                child: Center(
                                  child: SizedBox(
                                    key: const Key('next_prayer_curve'),
                                    width: math.min(
                                      MediaQuery.of(context).size.width * 0.72,
                                      260.0,
                                    ),
                                    height: 122,
                                    child: CustomPaint(
                                      painter: _PrayerCountdownArcPainter(
                                        progress: countdownProgress.toDouble(),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              Align(
                                alignment: Alignment.bottomCenter,
                                child: Padding(
                                  padding: const EdgeInsets.only(bottom: 3),
                                  child: AnimatedSwitcher(
                                    duration: const Duration(milliseconds: 450),
                                    switchInCurve: Curves.easeOutCubic,
                                    switchOutCurve: Curves.easeInCubic,
                                    transitionBuilder: (child, animation) =>
                                        SlideTransition(
                                      position: Tween<Offset>(
                                        begin: const Offset(0.18, 0),
                                        end: Offset.zero,
                                      ).animate(animation),
                                      child: FadeTransition(
                                        opacity: animation,
                                        child: child,
                                      ),
                                    ),
                                    child: Column(
                                      key: ValueKey(
                                        '$_prayerSlideIndex-${displayedCountdown.nameKey}-${displayedCountdown.statusKey}-${displayedCountdown.detailKey}',
                                      ),
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          nextName,
                                          key: const Key('next_prayer_name'),
                                          style: TextStyle(
                                            color: (displayedCountdown.isProhibited ||
                                                    displayedCountdown.isImminent)
                                                ? AppColors.warmAmber
                                                : AppColors.primaryText,
                                            fontSize: 21,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                        if (displayedCountdown.detailKey != null) ...[
                                          const SizedBox(height: 1),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 2,
                                            ),
                                            decoration: BoxDecoration(
                                              color: AppColors.warmAmber,
                                              borderRadius: BorderRadius.circular(12),
                                            ),
                                            child: Text(
                                              s.t(displayedCountdown.detailKey!),
                                              style: const TextStyle(
                                                color: Color(0xFF241407),
                                                fontSize: 10,
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                          ),
                                        ],
                                        const SizedBox(height: 1),
                                        Text(
                                          s.t(displayedCountdown.statusKey),
                                          key: const Key('next_prayer_remaining_label'),
                                          style: const TextStyle(
                                            color: AppColors.secondaryText,
                                            fontSize: 13,
                                          ),
                                        ),
                                        Text(
                                          _countdown(remaining, s),
                                          key: const Key('next_prayer_countdown'),
                                          style: const TextStyle(
                                            color: AppColors.primaryText,
                                            fontSize: 24,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        Align(
                          alignment: Alignment.center,
                          child: Wrap(
                            alignment: WrapAlignment.center,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              Container(
                                key: const Key('home_location_chip'),
                                height: 34,
                                padding: const EdgeInsets.symmetric(horizontal: 9),
                                decoration: BoxDecoration(
                                  color: AppColors.activeSurface,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: PopupMenuButton<String>(
                                  key: const Key('home_location_dropdown'),
                                  tooltip: lang == 'bn'
                                      ? 'জেলা পরিবর্তন করুন'
                                      : 'Change location',
                                  padding: EdgeInsets.zero,
                                  color: colorScheme.surface,
                                  surfaceTintColor: Colors.transparent,
                                  onSelected: _saveCity,
                                  itemBuilder: (menuContext) => [
                                    for (final item in cities)
                                      PopupMenuItem<String>(
                                        value: item.id,
                                        child: Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                item.name(lang),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: TextStyle(
                                                  color: colorScheme.onSurface,
                                                  fontSize: 14,
                                                  fontWeight: item.id == city.id
                                                      ? FontWeight.w700
                                                      : FontWeight.w500,
                                                ),
                                              ),
                                            ),
                                            if (item.id == city.id)
                                              Icon(
                                                Icons.check,
                                                size: 18,
                                                color: colorScheme.primary,
                                              ),
                                          ],
                                        ),
                                      ),
                                  ],
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.location_on,
                                        size: 16,
                                        color: AppColors.primaryText,
                                      ),
                                      const SizedBox(width: 4),
                                      ConstrainedBox(
                                        constraints: const BoxConstraints(maxWidth: 112),
                                        child: Text(
                                          city.name(lang),
                                          key: const Key('home_location_name'),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: AppColors.primaryText,
                                            fontSize: 13,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                      const Icon(
                                        Icons.keyboard_arrow_down,
                                        size: 18,
                                        color: AppColors.primaryText,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              _HomeInfoChip(
                                key: const Key('home_sunrise_chip'),
                                icon: Icons.wb_sunny,
                                label: lang == 'bn' ? 'সূর্যোদয়' : 'Sunrise',
                                value: _clockTime(prayers.sunrise, s),
                              ),
                              _HomeInfoChip(
                                key: const Key('home_sunset_chip'),
                                icon: Icons.wb_twilight,
                                label: lang == 'bn' ? 'সূর্যাস্ত' : 'Sunset',
                                value: _clockTime(prayers.maghrib, s),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          lang == 'bn'
                              ? 'সূর্যাস্তের সময় মাগরিবের গণনাকৃত সময়ের সমতুল্য ধরে দেখানো হয়েছে'
                              : 'Sunset is approximated by the calculated Maghrib time',
                          style: const TextStyle(
                            color: AppColors.secondaryText,
                            fontSize: 10,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (hijriDate.month == 9) ...[
                    Padding(
                      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                      child: Container(
                        key: const Key('home_ramadan_banner'),
                        clipBehavior: Clip.antiAlias,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [Color(0xFF0B3B36), Color(0xFF17665A), Color(0xFF102D3A)],
                          ),
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(color: const Color(0xFF72CFC0).withOpacity(0.28)),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF0B3B36).withOpacity(0.20),
                              blurRadius: 18,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: Stack(
                          children: [
                            Positioned.fill(child: CustomPaint(painter: _RamadanHomeArtworkPainter())),
                            Positioned(
                              top: -54,
                              right: -38,
                              child: Container(
                                width: 190,
                                height: 190,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  gradient: RadialGradient(
                                    colors: [
                                      const Color(0xFF8BE3D0).withOpacity(0.20),
                                      const Color(0xFF8BE3D0).withOpacity(0.02),
                                      Colors.transparent,
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(17),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        width: 38,
                                        height: 38,
                                        decoration: BoxDecoration(
                                          color: const Color(0xFFFFD98A).withOpacity(0.15),
                                          shape: BoxShape.circle,
                                          border: Border.all(color: const Color(0xFFFFD98A).withOpacity(0.35)),
                                        ),
                                        child: const Icon(Icons.nightlight_round, color: Color(0xFFFFD98A), size: 21),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Text(
                                          lang == 'bn' ? 'রমজান' : 'Ramadan',
                                          style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800, letterSpacing: 0.2),
                                        ),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                        decoration: BoxDecoration(
                                          color: Colors.white.withOpacity(0.10),
                                          borderRadius: BorderRadius.circular(20),
                                          border: Border.all(color: Colors.white.withOpacity(0.16)),
                                        ),
                                        child: Text(
                                          lang == 'bn' ? 'রমজান ${s.digits(hijriDate.day)}' : 'Day ${hijriDate.day}',
                                          style: const TextStyle(color: Color(0xFFFFE6B0), fontSize: 11, fontWeight: FontWeight.w700),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 13),
                                  Text(city.name(lang), style: const TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.w500)),
                                  const SizedBox(height: 10),
                                  Row(
                                    children: [
                                      Expanded(child: _RamadanHomeTime(label: lang == 'bn' ? 'সেহরি শেষ' : 'Suhoor ends', time: _clockTime(prayers.fajr, s))),
                                      const SizedBox(width: 10),
                                      Expanded(child: _RamadanHomeTime(label: lang == 'bn' ? 'ইফতার' : 'Iftar', time: _clockTime(prayers.maghrib, s))),
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                  Builder(builder: (context) {
                                    final target = _now.isBefore(prayers.fajr)
                                        ? prayers.fajr
                                        : _now.isBefore(prayers.maghrib)
                                            ? prayers.maghrib
                                            : tomorrow.fajr;
                                    final label = target == prayers.maghrib
                                        ? (lang == 'bn' ? 'ইফতার পর্যন্ত বাকি' : 'Time until Iftar')
                                        : (lang == 'bn' ? 'সেহরি শেষ হতে বাকি' : 'Time until Suhoor ends');
                                    return Row(
                                      children: [
                                        const Icon(Icons.timer_outlined, color: Color(0xFFFFD98A), size: 17),
                                        const SizedBox(width: 7),
                                        Expanded(child: Text(label, style: const TextStyle(color: Colors.white70, fontSize: 11))),
                                        Text(
                                          _countdown(target.difference(_now), s),
                                          style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w800),
                                        ),
                                      ],
                                    );
                                  }),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 16, 4),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            lang == 'bn' ? 'নামাজের সময়সূচি' : 'Prayer Times',
                            style: const TextStyle(
                              color: AppColors.primaryText,
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        PopupMenuButton<PrayerCalculation>(
                          tooltip: s.t('calculation_method'),
                          icon: const Icon(Icons.tune, color: AppColors.secondaryText),
                          initialValue: _method,
                          onSelected: _saveMethod,
                          itemBuilder: (context) => [
                            PopupMenuItem(
                              value: PrayerCalculation.karachi,
                              child: Text(s.t('karachi')),
                            ),
                            PopupMenuItem(
                              value: PrayerCalculation.muslimWorldLeague,
                              child: Text(s.t('mwl')),
                            ),
                            PopupMenuItem(
                              value: PrayerCalculation.egyptian,
                              child: Text(s.t('egypt')),
                            ),
                            PopupMenuItem(
                              value: PrayerCalculation.dubai,
                              child: Text(s.t('dubai')),
                            ),
                          ],
                        ),
                        PopupMenuButton<bool>(
                          tooltip: s.t('asr_method'),
                          icon: const Icon(Icons.access_time, color: AppColors.secondaryText),
                          initialValue: _hanafi,
                          onSelected: _saveAsr,
                          itemBuilder: (context) => [
                            PopupMenuItem(value: true, child: Text(s.t('hanafi'))),
                            PopupMenuItem(value: false, child: Text(s.t('shafi'))),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    key: const Key('home_prayer_times_card'),
                    margin: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: AppSurfaceStyles.middleCard(radius: 24),
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      children: [
                        for (var i = 0; i < todayEntries.length; i++) ...[
                          Builder(
                            builder: (context) {
                              final entry = todayEntries[i];
                              final endTime = DailyPrayerTimes.prayerEndTime(
                                prayerKey: entry.key,
                                nextPrayer: i < todayEntries.length - 1
                                    ? todayEntries[i + 1].value
                                    : entry.value,
                                sunrise: prayers.sunrise,
                                maghrib: prayers.maghrib,
                                nextFajr: tomorrow.fajr,
                              );
                              final isNext = countdownPlan.items.any(
                                (item) => item.nameKey == entry.key && item.statusKey == 'starts_in',
                              );
                              final isDone = prayerDoneKeys.contains(entry.key);
                              final icon = switch (entry.key) {
                                'fajr' => Icons.wb_twilight,
                                'dhuhr' => Icons.wb_sunny,
                                'asr' => Icons.wb_sunny_outlined,
                                'maghrib' => Icons.cloud,
                                _ => Icons.nightlight_round,
                              };
                              return InkWell(
                                onTap: () => _openTool(
                                  context,
                                  const IbadahToolsScreen(section: IbadahToolsSection.prayers),
                                ),
                                child: Container(
                                  decoration: isNext
                                      ? AppSurfaceStyles.activeRow(radius: 12)
                                      : null,
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 0),
                                    child: Row(
                                      children: [
                                      Icon(
                                        icon,
                                        size: 21,
                                        color: isNext
                                            ? AppColors.warmAmber
                                            : isDone
                                                ? AppColors.primaryAccent
                                                : AppColors.secondaryText,
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          s.t(entry.key),
                                          style: TextStyle(
                                            color: isNext
                                                ? AppColors.primaryText
                                                : isDone
                                                    ? AppColors.primaryAccent
                                                    : AppColors.secondaryText,
                                            fontSize: 15,
                                            fontWeight: isNext ? FontWeight.w700 : FontWeight.w500,
                                          ),
                                        ),
                                      ),
                                      if (isNext)
                                        Container(
                                          width: 8,
                                          height: 8,
                                          margin: const EdgeInsets.only(right: 10),
                                          decoration: const BoxDecoration(
                                            color: AppColors.warmAmber,
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                      SizedBox(
                                        width: 150,
                                        child: Align(
                                          alignment: Alignment.centerRight,
                                          child: FittedBox(
                                            fit: BoxFit.scaleDown,
                                            alignment: Alignment.centerRight,
                                            child: Text(
                                              '${_clockTime(entry.value, s)} - ${_clockTime(endTime, s)}',
                                              maxLines: 1,
                                              style: TextStyle(
                                                color: isNext
                                                    ? AppColors.primaryText
                                                    : AppColors.secondaryText,
                                                fontSize: 14,
                                                fontWeight: isNext ? FontWeight.w700 : FontWeight.w500,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      IconButton(
                                        key: Key('home_prayer_toggle_${entry.key}'),
                                        constraints: const BoxConstraints(
                                          minWidth: 36,
                                          minHeight: 36,
                                        ),
                                        visualDensity: VisualDensity.compact,
                                        padding: EdgeInsets.zero,
                                        tooltip: isDone
                                            ? (lang == 'bn' ? 'আদায় করা হয়েছে' : 'Marked complete')
                                            : (lang == 'bn' ? 'নামাজ আদায় হয়েছে চিহ্নিত করুন' : 'Mark prayer complete'),
                                        onPressed: () => _togglePrayerFromHome(
                                          entry.key,
                                          prayerDoneKeys,
                                          todayKey,
                                        ),
                                        icon: Icon(
                                          isDone
                                              ? Icons.check_circle
                                              : Icons.radio_button_unchecked,
                                          color: isDone
                                              ? AppColors.primaryAccent
                                              : AppColors.secondaryText,
                                          size: 20,
                                        ),
                                      ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                          if (i < todayEntries.length - 1)
                            const Divider(
                              height: 1,
                              thickness: .5,
                              indent: 54,
                              endIndent: 16,
                              color: AppColors.subtleBorder,
                            ),
                        ],
                        const Divider(height: 1, color: AppColors.subtleBorder),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                          child: Row(
                            children: [
                              Expanded(
                                child: TextButton.icon(
                                  onPressed: () => _openTool(
                                    context,
                                    const IbadahToolsScreen(section: IbadahToolsSection.prayers),
                                  ),
                                  icon: const Icon(Icons.notifications_none,
                                      color: AppColors.primaryText),
                                  style: TextButton.styleFrom(
                                    minimumSize: const Size(0, 40),
                                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                  ),
                                  label: Text(
                                    lang == 'bn' ? 'নামাজের হিসাব' : 'Prayer tracker',
                                    style: const TextStyle(color: AppColors.primaryText),
                                  ),
                                ),
                              ),
                              Container(
                                width: 1,
                                height: 34,
                                color: AppColors.subtleBorder,
                              ),
                              Expanded(
                                child: TextButton.icon(
                                  key: const Key('home_middle_calendar_button'),
                                  onPressed: () => _openPrayerCalendar(context),
                                  style: TextButton.styleFrom(
                                    minimumSize: const Size(0, 40),
                                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                  ),
                                  icon: const Icon(
                                    Icons.calendar_month_outlined,
                                    color: AppColors.primaryText,
                                    size: 20,
                                  ),
                                  label: Text(
                                    lang == 'bn' ? 'ক্যালেন্ডার' : 'Calendar',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: AppColors.primaryText,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
                    child: Text(
                      lang == 'bn' ? 'আজকের ট্র্যাকার' : "Today's Trackers",
                      style: const TextStyle(
                        color: AppColors.primaryText,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Row(
                      children: [
                        Expanded(
                          child: _HomeTrackerCard(
                            key: const Key('home_prayer_tracker_card'),
                            title: lang == 'bn' ? 'নামাজ ট্র্যাকার' : 'Prayer Tracker',
                            detail: lang == 'bn'
                                ? '${s.digits('$prayerDone / 5')} সম্পন্ন'
                                : '$prayerDone / 5 completed',
                            icon: Icons.access_time_rounded,
                            progress: prayerDone / 5,
                            onTap: () => _openTool(
                              context,
                              const IbadahToolsScreen(
                                section: IbadahToolsSection.prayers,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _HomeTrackerCard(
                            key: const Key('home_daily_amal_tracker_card'),
                            title: lang == 'bn' ? 'দৈনিক আমল' : 'Daily Amal',
                            detail: lang == 'bn'
                                ? '${s.digits('$dailyAmalDone / 6')} সম্পন্ন'
                                : '$dailyAmalDone / 6 completed',
                            icon: Icons.checklist_rounded,
                            progress: dailyAmalDone / 6,
                            onTap: () => _openTool(
                              context,
                              const IbadahToolsScreen(
                                section: IbadahToolsSection.dailyAmal,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 2),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            lang == 'bn' ? 'টপ ফিচার' : 'Top Features',
                            style: const TextStyle(
                              color: AppColors.primaryText,
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        TextButton(
                          style: TextButton.styleFrom(
                            minimumSize: const Size(0, 32),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          onPressed: () => ref.read(mainNavigationIndexProvider.notifier).state = 4,
                          child: Text(
                            lang == 'bn' ? 'আরও দেখুন' : 'See all',
                            style: const TextStyle(
                              color: AppColors.primaryAccent,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: GridView(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 3,
                        mainAxisExtent: 102,
                        mainAxisSpacing: 6,
                        crossAxisSpacing: 6,
                      ),
                      children: [
                        _HomeCircleFeature(
                          title: lang == 'bn' ? 'আল্লাহর ৯৯ নাম' : '99 Names of Allah',
                          icon: Icons.favorite_outline,
                          titleMaxLines: 2,
                          onTap: () => _openTool(
                            context,
                            const IbadahToolsScreen(section: IbadahToolsSection.names),
                          ),
                        ),
                        _HomeCircleFeature(
                          title: lang == 'bn' ? 'আল-কুরআন' : 'Al Quran',
                          icon: Icons.menu_book_rounded,
                          titleMaxLines: 2,
                          onTap: () => _openTool(context, const ShortSurahsScreen()),
                        ),
                        _HomeCircleFeature(
                          title: lang == 'bn' ? 'হাদিস' : 'Hadith',
                          icon: Icons.menu_book_outlined,
                          onTap: () => ref.read(mainNavigationIndexProvider.notifier).state = 2,
                        ),
                        _HomeCircleFeature(
                          title: lang == 'bn' ? 'রুকইয়াহ' : 'Ruqyah',
                          icon: Icons.auto_awesome_outlined,
                          onTap: () => _openTool(context, const RuqyahScreen()),
                        ),
                        _HomeCircleFeature(
                          title: lang == 'bn' ? 'তাসবিহ' : 'Tasbih',
                          icon: Icons.fingerprint,
                          onTap: () => _openTool(context, const TasbihScreen()),
                        ),
                        _HomeCircleFeature(
                          title: lang == 'bn' ? 'সকাল-সন্ধ্যা' : 'Morning & Evening',
                          icon: Icons.wb_twilight,
                          titleMaxLines: 2,
                          onTap: () => _openTool(
                            context,
                            const HadithDuaScreen(section: HadithDuaSection.morningEveningDua),
                          ),
                        ),
                        _HomeCircleFeature(
                          title: lang == 'bn' ? 'দৈনন্দিন ব্যবহার' : 'Dua Topics',
                          icon: Icons.volunteer_activism_outlined,
                          titleMaxLines: 2,
                          onTap: () => _openTool(
                            context,
                            const HadithDuaScreen(section: HadithDuaSection.dailyDua),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 18, 18, 10),
                    child: Text(
                      s.t('daily_hadith'),
                      style: const TextStyle(
                        color: AppColors.primaryText,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: hadithAsync.when(
                      loading: () => const Card(
                        color: AppColors.middleSurface,
                        child: Padding(
                          padding: EdgeInsets.all(18),
                          child: LinearProgressIndicator(),
                        ),
                      ),
                      error: (error, stack) => Card(
                        color: AppColors.middleSurface,
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Text(
                            s.t('daily_hadith_empty'),
                            style: const TextStyle(color: AppColors.primaryText),
                          ),
                        ),
                      ),
                      data: (list) {
                        final eligible = list
                            .where((item) => item.verified && item.dailyEligible)
                            .toList();
                        // Keep the Home screen card brief in both languages.
                        // Fall back to all verified daily hadith if no short entries exist.
                        final shortEligible = eligible.where((item) =>
                            item.banglaTranslation.runes.length <= 115 &&
                            item.englishTranslation.runes.length <= 125).toList();
                        final dailyItems =
                            shortEligible.isNotEmpty ? shortEligible : eligible;
                        if (eligible.isEmpty) {
                          return Card(
                            color: AppColors.middleSurface,
                            child: Padding(
                              padding: const EdgeInsets.all(18),
                              child: Text(
                                s.t('daily_hadith_empty'),
                                style: const TextStyle(color: AppColors.primaryText),
                              ),
                            ),
                          );
                        }
                        final item = dailyItems[
                            dailyHadithIndex(_now, dailyItems.length)];
                        return Card(
                          color: AppColors.middleSurface,
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  lang == 'bn' ? item.category : item.categoryEn,
                                  style: const TextStyle(
                                    color: AppColors.primaryAccent,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                if (item.arabicText.isNotEmpty)
                                  Directionality(
                                    textDirection: TextDirection.rtl,
                                    child: Text(
                                      item.arabicText,
                                      textAlign: TextAlign.right,
                                      style: const TextStyle(
                                        color: AppColors.primaryText,
                                        fontSize: 20,
                                        height: 1.65,
                                      ),
                                    ),
                                  ),
                                const SizedBox(height: 12),
                                Text(
                                  lang == 'bn' ? item.banglaTranslation : item.englishTranslation,
                                  style: TextStyle(
                                    color: AppColors.primaryText,
                                    fontSize: lang == 'bn' ? 17 : 15,
                                    fontWeight: lang == 'bn'
                                        ? FontWeight.w500
                                        : FontWeight.normal,
                                    height: lang == 'bn' ? 1.65 : 1.5,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  '${s.t('source')}: ${item.source}  •  ${s.t('reference')}: ${item.reference}',
                                  style: const TextStyle(
                                    color: AppColors.secondaryText,
                                    fontSize: 11,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}


class _HomeInfoChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _HomeInfoChip({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 138,
      height: 38,
      padding: const EdgeInsets.symmetric(horizontal: 9),
      decoration: BoxDecoration(
        color: AppColors.activeSurface,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 17, color: AppColors.primaryAccent),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.secondaryText,
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: AppColors.primaryText,
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HomeTrackerCard extends StatelessWidget {
  final String title;
  final String detail;
  final IconData icon;
  final double progress;
  final VoidCallback onTap;

  const _HomeTrackerCard({
    super.key,
    required this.title,
    required this.detail,
    required this.icon,
    required this.progress,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          constraints: const BoxConstraints(minHeight: 82),
          padding: const EdgeInsets.all(9),
          decoration: AppSurfaceStyles.middleCard(radius: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Icon(icon, size: 18, color: AppColors.primaryAccent),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.primaryText,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 5),
              Text(
                detail,
                style: const TextStyle(
                  color: AppColors.secondaryText,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: progress.clamp(0.0, 1.0).toDouble(),
                  minHeight: 4,
                  backgroundColor: AppColors.subtleBorder,
                  valueColor: const AlwaysStoppedAnimation<Color>(
                    AppColors.primaryAccent,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LanguageChoice extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _LanguageChoice({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? AppColors.activeSurface : Colors.transparent,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : AppColors.secondaryText,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class _PrayerCountdownArcPainter extends CustomPainter {
  final double progress;

  const _PrayerCountdownArcPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    const strokeWidth = 9.0;
    // A compact, almost circular arch leaves breathing room at both sides.
    final centerY = size.height - strokeWidth / 2 - 1;
    final horizontalInset = math.min(10.0, size.width / 12);
    final arcTop = strokeWidth / 2 + 1;
    if (centerY <= arcTop || size.width <= horizontalInset * 2) return;
    final track = Paint()
      ..color = const Color(0x66FFFFFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;
    final active = Paint()
      ..color = const Color(0xFFE8F4F2)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    // The narrowed ellipse makes the arch rounder. The prayer name and
    // countdown remain centered inside its open lower half.
    final arcRect = Rect.fromLTRB(
      horizontalInset,
      arcTop,
      size.width - horizontalInset,
      2 * centerY - arcTop,
    );
    canvas.drawArc(arcRect, math.pi, math.pi, false, track);
    canvas.drawArc(
      arcRect,
      math.pi,
      math.pi * progress.clamp(0.0, 1.0).toDouble(),
      false,
      active,
    );
  }

  @override
  bool shouldRepaint(covariant _PrayerCountdownArcPainter oldDelegate) =>
      oldDelegate.progress != progress;
}

class _HomeCircleFeature extends StatelessWidget {
  final String title;
  final IconData icon;
  final int titleMaxLines;
  final VoidCallback onTap;

  const _HomeCircleFeature({
    required this.title,
    required this.icon,
    required this.onTap,
    this.titleMaxLines = 1,
  });

  @override
  Widget build(BuildContext context) {
    // Keep the Top Features palette identical in Light, Dark and System modes.
    return SizedBox(
      width: 76,
      child: Material(
        color: AppColors.middleSurface,
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Column(
          children: [
            SizedBox(
              width: 53,
              height: 53,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Container(
                    width: 53,
                    height: 53,
                    decoration: const BoxDecoration(
                      color: AppColors.activeSurface,
                      shape: BoxShape.circle,
                    ),
                  ),
                  Icon(
                    icon,
                    color: AppColors.primaryText,
                    size: 24,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Text(
              title,
              maxLines: titleMaxLines,
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: AppColors.secondaryText,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
          ),
        ),
      ),
    );
  }
}

class _RamadanHomeTime extends StatelessWidget {
  final String label;
  final String time;

  const _RamadanHomeTime({required this.label, required this.time});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.10),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: Colors.white70, fontSize: 11)),
          const SizedBox(height: 3),
          Text(
            time,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}


class _RamadanHomeArtworkPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final glow = Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0xFFB8F1DE).withOpacity(0.16),
          const Color(0xFFB8F1DE).withOpacity(0.02),
          Colors.transparent,
        ],
      ).createShader(Rect.fromCircle(center: Offset(w * 0.82, h * 0.22), radius: h * 0.72));
    canvas.drawCircle(Offset(w * 0.82, h * 0.22), h * 0.72, glow);

    final stars = Paint()..color = const Color(0xFFFFE8B8).withOpacity(0.58);
    for (var i = 0; i < 24; i++) {
      final x = w * (0.48 + ((i * 37) % 49) / 100);
      final y = h * (0.08 + ((i * 23) % 47) / 100);
      canvas.drawCircle(Offset(x, y), i % 5 == 0 ? 1.5 : 0.8, stars);
    }

    final moonPaint = Paint()..color = const Color(0xFFFFE5A6).withOpacity(0.90);
    final moonCut = Paint()..color = const Color(0xFF17665A).withOpacity(0.92);
    final moonCenter = Offset(w * 0.83, h * 0.22);
    canvas.drawCircle(moonCenter, 17, moonPaint);
    canvas.drawCircle(moonCenter.translate(8, -5), 16, moonCut);

    final silhouette = Paint()
      ..color = const Color(0xFF071F27).withOpacity(0.38)
      ..style = PaintingStyle.fill;
    final mosque = Path()
      ..moveTo(w * 0.43, h)
      ..lineTo(w * 0.43, h * 0.78)
      ..quadraticBezierTo(w * 0.50, h * 0.55, w * 0.57, h * 0.78)
      ..lineTo(w * 0.57, h)
      ..moveTo(w * 0.60, h)
      ..lineTo(w * 0.60, h * 0.70)
      ..quadraticBezierTo(w * 0.70, h * 0.43, w * 0.80, h * 0.70)
      ..lineTo(w * 0.80, h)
      ..moveTo(w * 0.82, h)
      ..lineTo(w * 0.82, h * 0.79)
      ..lineTo(w * 0.88, h * 0.79)
      ..lineTo(w * 0.88, h * 0.56)
      ..lineTo(w * 0.90, h * 0.56)
      ..lineTo(w * 0.90, h * 0.48)
      ..lineTo(w * 0.92, h * 0.56)
      ..lineTo(w * 0.94, h * 0.56)
      ..lineTo(w * 0.94, h * 0.79)
      ..lineTo(w, h * 0.79)
      ..lineTo(w, h)
      ..close();
    canvas.drawPath(mosque, silhouette);

    final minaret = Path()
      ..moveTo(w * 0.51, h)
      ..lineTo(w * 0.51, h * 0.62)
      ..lineTo(w * 0.525, h * 0.58)
      ..lineTo(w * 0.54, h * 0.62)
      ..lineTo(w * 0.54, h)
      ..close();
    canvas.drawPath(minaret, silhouette);
    canvas.drawRect(Rect.fromLTWH(w * 0.505, h * 0.56, w * 0.04, h * 0.025), silhouette);
    canvas.drawCircle(Offset(w * 0.525, h * 0.54), 2.2, Paint()..color = const Color(0xFFFFD98A).withOpacity(0.65));
    canvas.drawRect(
      Rect.fromLTWH(w * 0.40, h * 0.94, w * 0.60, h * 0.06),
      Paint()..color = const Color(0xFF061B22).withOpacity(0.18),
    );
  }

  @override
  bool shouldRepaint(covariant _RamadanHomeArtworkPainter oldDelegate) => false;
}
