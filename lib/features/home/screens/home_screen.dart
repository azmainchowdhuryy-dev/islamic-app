import '../models/prayer_location_preferences.dart';
import '../widgets/prayer_location_screen.dart';
import '../../../core/time/prayer_clock.dart';

import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show FontFeature, PathOperation;

import 'package:flutter/foundation.dart' show ValueNotifier, ValueListenable;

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
import '../../../core/time/bangladesh_clock.dart';
import '../../calendar/screens/prayer_calendar_screen.dart';
import '../../hadith/providers/hadith_provider.dart';
import '../../hadith/screens/hadith_detail_screen.dart';
import '../../hadith/screens/hadith_dua_screen.dart';
import '../../settings/screens/ibadah_tools_screen.dart';
import '../../bookmarks/screens/saved_bookmarks_screen.dart';
import '../../worship_guide/worship_guide_screen.dart';
import '../services/daily_hadith_index.dart';
import '../services/special_day_reading.dart';
import '../models/home_city.dart';
import '../widgets/ramadan_home_card.dart';
import '../../../shared/widgets/hijri_moon_sighting_note.dart';
import '../../../shared/widgets/noor_emerald_style.dart' show NoorBrandLockup;
import '../../../shared/widgets/noor_rating_card.dart';
import '../widgets/noor_daily_ayah.dart';
import '../../ramadan/screens/ramadan_corner_screen.dart';
import '../../ramadan/widgets/ramadan_dashboard_widgets.dart';
import '../../sins_guide/sins_guide_screen.dart';
import '../widgets/eid_greeting_dialog.dart';
import '../widgets/friday_kahf_dialog.dart';
import '../widgets/friday_home_card.dart';
import '../services/prayer_calculator.dart';
import 'tahajjud_guide_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen>
    with WidgetsBindingObserver {
  final _prayerGuideAnchor = GlobalKey();
  final _wuduGuideAnchor = GlobalKey();
  String _cityId = 'dhaka';

  void _scrollToWorshipGuide(GlobalKey anchor) {
    final target = anchor.currentContext;
    if (target == null) return;
    Scrollable.ensureVisible(
      target,
      alignment: 0.04,
      duration:
          MediaQuery.disableAnimationsOf(target)
              ? Duration.zero
              : const Duration(milliseconds: 420),
      curve: Curves.easeInOutCubic,
    );
  }

  int _hijriOffset = 0;
  late final ValueNotifier<DateTime> _liveClock;
  DateTime get _instant => _liveClock.value;
  late int _lastPageMinute;
  ({String? zone, String lang})? _homeClockContext;
  DateTime? _nextHomeBoundary;
  late DateTime _kahfOpenedAt;
  bool _kahfPromptPending = false;
  String? _kahfShownDate;
  bool _kahfResetOnResume = false;
  Timer? _clock;
  Timer? _prayerSlideTimer;
  Timer? _eidGreetingTimer;
  final _prayerSlideIndex = ValueNotifier<int>(0);
  String? _homePrayerOverrideDateKey;
  Set<String>? _homePrayerDoneOverride;
  Future<void> _prayerWriteQueue = Future<void>.value();
  bool _eidGreetingScheduled = false;

  @override
  void initState() {
    super.initState();
    final clock = ref.read(appClockProvider);
    _liveClock = ValueNotifier<DateTime>(clock());
    _lastPageMinute = _instant.millisecondsSinceEpoch ~/ 60000;
    _kahfOpenedAt = _instant;
    WidgetsBinding.instance.addObserver(this);
    final prefs = ref.read(sharedPrefsProvider);
    _cityId = prefs.getString('home_city') ?? 'dhaka';
    _hijriOffset = (prefs.getInt('hijri_offset') ?? 0).clamp(-1, 1).toInt();
    _clock = Timer.periodic(const Duration(seconds: 1), (_) => _tick(clock()));
    _prayerSlideTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (mounted) _prayerSlideIndex.value++;
    });
  }

  // Seconds update only the two countdown labels. Refresh the Home snapshot
  // at minute/prayer boundaries for schedule, date and special-day changes.
  void _tick(DateTime instant) {
    if (!mounted) return;
    _liveClock.value = instant;
    final minute = instant.millisecondsSinceEpoch ~/ 60000;
    final schedule = _homeClockContext;
    final local = schedule == null ? null : prayerClock(instant, schedule.zone);
    final boundary = _nextHomeBoundary;
    if (minute != _lastPageMinute ||
        (local != null && boundary != null && !local.isBefore(boundary))) {
      _lastPageMinute = minute;
      _nextHomeBoundary = null;
      setState(() {});
    }
    if (schedule != null && local != null) {
      _considerFridayKahf(schedule.zone, schedule.lang, local);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _clock?.cancel();
    _prayerSlideTimer?.cancel();
    _eidGreetingTimer?.cancel();
    _liveClock.dispose();
    _prayerSlideIndex.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      _kahfResetOnResume = true;
    } else if (state == AppLifecycleState.resumed && _kahfResetOnResume) {
      _kahfResetOnResume = false;
      final instant = ref.read(appClockProvider)();
      _kahfOpenedAt = instant;
      _tick(instant);
      setState(() {});
    }
  }

  bool get _canPresentKahf {
    final state = WidgetsBinding.instance.lifecycleState;
    return mounted &&
        (state == null || state == AppLifecycleState.resumed) &&
        ref.read(mainNavigationIndexProvider) == 0 &&
        ModalRoute.of(context)?.isCurrent == true;
  }

  void _considerFridayKahf(String? zone, String language, DateTime localNow) {
    final date = prayerDate(localNow).toIso8601String().substring(0, 10);
    final prefs = ref.read(sharedPrefsProvider);
    if (_kahfPromptPending ||
        localNow.weekday != DateTime.friday ||
        _instant.difference(_kahfOpenedAt) < fridayKahfDelay ||
        _kahfShownDate == date ||
        prefs.getString(fridayKahfShownKey) == date ||
        !_canPresentKahf) {
      return;
    }
    _kahfPromptPending = true;
    WidgetsBinding.instance.ensureVisualUpdate();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      try {
        if (!_canPresentKahf) return;
        final instant = ref.read(appClockProvider)();
        final current = prayerClock(instant, zone);
        if (current.weekday != DateTime.friday ||
            prayerDate(current).toIso8601String().substring(0, 10) != date ||
            instant.difference(_kahfOpenedAt) < fridayKahfDelay) {
          return;
        }
        _kahfShownDate = date;
        final decision = showDialog<bool>(
          context: context,
          builder: (_) => FridayKahfDialog(language: language),
        );
        unawaited(_persistFridayKahf(date));
        if (await decision == true && mounted && _canPresentKahf) {
          await _openTool(context, FridayKahfReader(language: language));
        }
      } finally {
        _kahfPromptPending = false;
      }
    });
  }

  Future<void> _persistFridayKahf(String date) async {
    try {
      await ref.read(sharedPrefsProvider).setString(fridayKahfShownKey, date);
    } catch (_) {
      // Retain the in-memory dismissal for this session.
    }
  }

  void _scheduleEidGreeting(String language, DateTime eidDate) {
    if (_eidGreetingScheduled) return;
    _eidGreetingScheduled = true;
    final dateKey =
        '${eidDate.year}-${eidDate.month.toString().padLeft(2, '0')}-${eidDate.day.toString().padLeft(2, '0')}';
    _eidGreetingTimer = Timer(const Duration(seconds: 8), () async {
      if (!mounted) return;
      final prefs = ref.read(sharedPrefsProvider);
      final key = 'eid_greeting_count_$dateKey';
      final shownCount = prefs.getInt(key) ?? 0;
      if (shownCount >= 2) return;
      await prefs.setInt(key, shownCount + 1);
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        barrierDismissible: true,
        builder: (_) => EidGreetingDialog(language: language),
      );
    });
  }

  Future<void> _saveCity(String value) async {
    final prefs = ref.read(sharedPrefsProvider);
    if (await prefs.setString('home_city', value) && mounted) {
      setState(() => _cityId = value);
      ref.read(homeCityRevisionProvider.notifier).state++;
      await NoorNotificationService.instance.syncFromPreferences(prefs);
    }
  }

  Future<void> _choosePrayerLocation(String language) async {
    final selected = await pickPrayerLocation(
      context,
      language: language,
      selectedCityId: _cityId,
    );
    if (!mounted || selected == null) return;
    await _confirmPrayerLocation(selected, language);
  }

  Future<void> _confirmPrayerLocation(
    HomeCity selected,
    String language,
  ) async {
    if (!mounted || selected.id == _cityId) return;
    final bn = language == 'bn';
    final confirmed = await showDialog<bool>(
      context: context,
      builder:
          (context) => AlertDialog(
            key: const Key('home_confirm_profile_location'),
            title: Text(
              bn ? 'এই লোকেশনটি সেট করতে চান?' : 'Set this location?',
            ),
            content: Text(
              bn
                  ? '${selected.name(language)} আপনার প্রোফাইল ও হোমের নামাজের সময়সূচিতে সেট হবে।'
                  : '${selected.name(language)} will be saved to your profile and used for prayer times on Home.',
            ),
            actions: [
              TextButton(
                key: const Key('home_cancel_profile_location'),
                onPressed: () => Navigator.of(context).pop(false),
                child: Text(bn ? 'না, আগেরটাই থাক' : 'No, keep current'),
              ),
              FilledButton(
                key: const Key('home_save_profile_location'),
                onPressed: () => Navigator.of(context).pop(true),
                child: Text(bn ? 'হ্যাঁ, সেট করুন' : 'Yes, set location'),
              ),
            ],
          ),
    );
    if (mounted && confirmed == true) await _saveCity(selected.id);
  }

  Future<void> _saveAsr(bool value, HomeCity city) async {
    final prefs = ref.read(sharedPrefsProvider);
    await prefs.setBool(
      prayerPreferenceKey('home_hanafi', city.countryCode),
      value,
    );
    if (mounted) setState(() {});
    await NoorNotificationService.instance.syncFromPreferences(prefs);
  }

  Future<void> _saveMethod(PrayerCalculation value, HomeCity city) async {
    final prefs = ref.read(sharedPrefsProvider);
    await prefs.setInt(
      prayerPreferenceKey('home_calc_method', city.countryCode),
      value.index,
    );
    if (mounted) setState(() {});
    await NoorNotificationService.instance.syncFromPreferences(prefs);
  }

  Future<void> _togglePrayerFromHome(
    String key,
    Set<String> current,
    String dateKey,
  ) async {
    final base =
        _homePrayerOverrideDateKey == dateKey
            ? (_homePrayerDoneOverride ?? current)
            : current;
    final next = Set<String>.from(base);
    if (!next.add(key)) next.remove(key);

    setState(() {
      _homePrayerOverrideDateKey = dateKey;
      _homePrayerDoneOverride = next;
    });

    final prefs = ref.read(sharedPrefsProvider);
    final write = _prayerWriteQueue.catchError((_) {}).then<void>((_) async {
      await prefs.setStringList('prayer_tracker_$dateKey', next.toList());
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

  String _withPeriod(DateTime value, AppStrings s) =>
      '${_clockTime(value, s)} ${value.hour < 12 ? 'AM' : 'PM'}';

  static String _countdown(Duration duration, AppStrings s) {
    if (duration.isNegative) duration = Duration.zero;
    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60);
    final seconds = duration.inSeconds.remainder(60);
    return '${s.digits(hours.toString().padLeft(2, '0'))}:${s.digits(minutes.toString().padLeft(2, '0'))}:${s.digits(seconds.toString().padLeft(2, '0'))}';
  }

  Future<void> _openPrayerCalendar(BuildContext context) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => const PrayerCalendarScreen()),
    );
    if (!mounted) return;
    final prefs = ref.read(sharedPrefsProvider);
    final savedCity = prefs.getString('home_city') ?? 'dhaka';
    setState(() {
      _cityId = savedCity;
      _hijriOffset = (prefs.getInt('hijri_offset') ?? 0).clamp(-1, 1).toInt();
    });
  }

  Future<void> _openTool(BuildContext context, Widget screen) async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<int>(homeCityRevisionProvider, (previous, next) {
      final selected =
          ref.read(sharedPrefsProvider).getString('home_city') ?? 'dhaka';
      if (mounted) setState(() => _cityId = selected);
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
        backgroundColor: const Color(0xFF052C23),
        body: citiesAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error:
              (error, stack) => Center(
                child: Text(
                  s.t('prayer_error'),
                  style: const TextStyle(color: AppColors.primaryText),
                ),
              ),
          data: (cities) {
            final city = cities.firstWhere(
              (item) => item.id == _cityId,
              orElse: () => cities.first,
            );
            final now = prayerClock(_instant, city.timeZone);
            _homeClockContext = (zone: city.timeZone, lang: lang);
            final options = prayerSettingsFor(
              ref.read(sharedPrefsProvider),
              city,
            );
            final prayers = DailyPrayerTimes.calculate(
              latitude: city.lat,
              longitude: city.lng,
              date: now,
              hanafi: options.hanafi,
              method: options.method,
              timeZone: city.timeZone,
            );
            final todayEntries = prayers.entries();
            final tomorrow = DailyPrayerTimes.calculate(
              latitude: city.lat,
              longitude: city.lng,
              date: prayerDate(now, 1),
              hanafi: options.hanafi,
              method: options.method,
              timeZone: city.timeZone,
            );
            final yesterday = DailyPrayerTimes.calculate(
              latitude: city.lat,
              longitude: city.lng,
              date: prayerDate(now, -1),
              hanafi: options.hanafi,
              method: options.method,
              timeZone: city.timeZone,
            );
            final countdownPlan = PrayerCountdownPlan.calculate(
              now: now,
              yesterday: yesterday,
              today: prayers,
              tomorrow: tomorrow,
            );
            const fivePrayers = {'fajr', 'dhuhr', 'asr', 'maghrib', 'isha'};
            final nextIndex = countdownPlan.items.indexWhere(
              (item) =>
                  item.statusKey == 'starts_in' &&
                  fivePrayers.contains(item.nameKey),
            );
            final orderedCountdowns = [
              if (nextIndex >= 0) countdownPlan.items[nextIndex],
              for (var i = 0; i < countdownPlan.items.length; i++)
                if (i != nextIndex) countdownPlan.items[i],
            ];
            _nextHomeBoundary = null;
            for (final target in [
              prayers.sunrise,
              for (final entry in todayEntries) entry.value,
              for (final entry in orderedCountdowns) entry.target,
            ]) {
              final previous = _nextHomeBoundary;
              if (target.isAfter(now) &&
                  (previous == null || target.isBefore(previous))) {
                _nextHomeBoundary = target;
              }
            }
            Widget buildPrayerHero(int slide) {
              final displayedCountdown =
                  orderedCountdowns[slide % orderedCountdowns.length];
              final isNextObligatory =
                  displayedCountdown.statusKey == 'starts_in' &&
                  fivePrayers.contains(displayedCountdown.nameKey);
              final nextName = s.t(displayedCountdown.nameKey);
              final prayerSky = now.isBefore(prayers.fajr)
                  ? _PrayerSky.night
                  : now.isBefore(prayers.sunrise)
                  ? _PrayerSky.dawn
                  : now.isBefore(prayers.asr)
                  ? _PrayerSky.day
                  : now.isBefore(prayers.maghrib)
                  ? _PrayerSky.afternoon
                  : now.isBefore(prayers.isha)
                  ? _PrayerSky.dusk
                  : _PrayerSky.night;
              final (startLabel, sunriseLabel) = switch (lang) {
                'bn' => ('শুরু', 'সূর্যোদয়ে শেষ'),
                'ar' => ('البداية', 'النهاية عند الشروق'),
                'hi' => ('शुरू', 'सूर्योदय पर समाप्त'),
                'ur' => ('آغاز', 'طلوعِ آفتاب پر ختم'),
                _ => ('Starts', 'Ends at sunrise'),
              };
              final String shownTime;
              String? fajrEndTime;
              if (displayedCountdown.nameKey == 'fajr') {
                final scheduleDay = displayedCountdown.target == tomorrow.fajr
                    ? tomorrow
                    : prayers;
                shownTime =
                    '$startLabel ${_withPeriod(scheduleDay.fajr, s)}';
                fajrEndTime =
                    '$sunriseLabel ${_withPeriod(scheduleDay.sunrise, s)}';
              } else {
                shownTime = _withPeriod(displayedCountdown.target, s);
              }
              final sceneDuration = MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 420);
              return Padding(
                padding: const EdgeInsets.fromLTRB(12, 4, 12, 3),
                child: Container(
                  key: const Key('next_prayer_arc'),
                  decoration: const BoxDecoration(
                    color: Color(0xFF08291F),
                    borderRadius: BorderRadius.all(Radius.circular(18)),
                  ),
                  foregroundDecoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: const Color(0xFFAF8A43)),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: AnimatedSwitcher(
                          duration: sceneDuration,
                          layoutBuilder: (current, previous) => Stack(
                            fit: StackFit.expand,
                            children: [
                              ...previous,
                              if (current != null) current,
                            ],
                          ),
                          child: Stack(
                            key: ValueKey('prayer_scene_${prayerSky.name}'),
                            fit: StackFit.expand,
                            children: [
                              CustomPaint(
                                painter: _PrayerSkyPainter(prayerSky),
                                child: const SizedBox.expand(),
                              ),
                              _MaghribMosqueArtwork(prayerSky),
                            ],
                          ),
                        ),
                      ),
                      const Positioned.fill(
                        child: DecoratedBox(
                          key: Key('prayer_scene_tint'),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                Color(0xFF061E17),
                                Color(0xFC062119),
                                Color(0x6609231A),
                                Color(0x0009231A),
                              ],
                              stops: [0, .34, .49, .63],
                            ),
                          ),
                        ),
                      ),
                      Row(
                        textDirection: TextDirection.ltr,
                        children: [
                          Expanded(
                            flex: 53,
                            child: _HomePrayerHeroText(
                              status:
                                  isNextObligatory
                                      ? (lang == 'bn'
                                          ? 'পরবর্তী নামাজ:'
                                          : lang == 'hi'
                                          ? 'अगली नमाज़:'
                                          : lang == 'ar'
                                          ? 'الصلاة القادمة:'
                                          : lang == 'ur'
                                          ? 'اگلی نماز:'
                                          : 'Next prayer:')
                                      : s.t(displayedCountdown.statusKey),
                              prayer: nextName,
                              time: shownTime,
                              clock: _liveClock,
                              timeZone: city.timeZone,
                              target: displayedCountdown.target,
                              strings: s,
                              detail:
                                  fajrEndTime ??
                                  (displayedCountdown.detailKey == null
                                      ? null
                                      : s.t(displayedCountdown.detailKey!)),
                              remainingLabel:
                                  isNextObligatory
                                      ? (lang == 'bn'
                                          ? 'নামাজের জন্য বাকি'
                                          : lang == 'hi'
                                          ? 'बाकी समय'
                                          : lang == 'ar'
                                          ? 'الوقت المتبقي'
                                          : lang == 'ur'
                                          ? 'باقی وقت'
                                          : 'Time remaining')
                                      : null,
                            ),
                          ),
                          const Spacer(flex: 47),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            }

            final bangladeshDate = DateTime(now.year, now.month, now.day);
            final banglaDate = BanglaDate.fromDateTime(bangladeshDate);
            const banglaMonthsEn = [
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

            const gregorianMonthsBn = [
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
            const gregorianMonthsEn = [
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
            const weekdaysBn = [
              'সোমবার',
              'মঙ্গলবার',
              'বুধবার',
              'বৃহস্পতিবার',
              'শুক্রবার',
              'শনিবার',
              'রবিবার',
            ];
            const weekdaysEn = [
              'Monday',
              'Tuesday',
              'Wednesday',
              'Thursday',
              'Friday',
              'Saturday',
              'Sunday',
            ];
            final weekdayLabel =
                lang == 'bn'
                    ? weekdaysBn[now.weekday - 1]
                    : weekdaysEn[now.weekday - 1];
            const hijriMonthsAr = [
              'مُحَرَّم',
              'صَفَر',
              'رَبِيعُ الأَوَّل',
              'رَبِيعُ الآخِر',
              'جُمَادَى الأُولَى',
              'جُمَادَى الآخِرَة',
              'رَجَب',
              'شَعْبَان',
              'رَمَضَان',
              'شَوَّال',
              'ذُو القَعْدَة',
              'ذُو الحِجَّة',
            ];
            const hijriMonthsBn = [
              'মহররম',
              'সফর',
              'রবিউল আউয়াল',
              'রবিউস সানি',
              'জমাদিউল আউয়াল',
              'জমাদিউস সানি',
              'রজব',
              'শাবান',
              'রমজান',
              'শাওয়াল',
              'জিলকদ',
              'জিলহজ',
            ];
            final hijriDate = HijriDateTime.fromGregorian(
              bangladeshDate,
            ).add(Duration(days: _hijriOffset));
            final tomorrowHijriDate = HijriDateTime.fromGregorian(
              bangladeshDate.add(const Duration(days: 1)),
            ).add(Duration(days: _hijriOffset));
            final showRamadanHome =
                hijriDate.month == 9 ||
                (tomorrowHijriDate.month == 9 && tomorrowHijriDate.day == 1);
            final eidAlFitr = hijriDate.month == 10 && hijriDate.day == 1;
            final eidAlAdha = hijriDate.month == 12 && hijriDate.day == 10;
            final isEid = eidAlFitr || eidAlAdha;
            if (isEid) _scheduleEidGreeting(lang, bangladeshDate);
            Future<void> openRamadanCorner() => _openTool(
              context,
              RamadanCornerScreen(
                cityName: city.name(lang),
                latitude: city.lat,
                longitude: city.lng,
                calculation: options.method,
                hanafi: options.hanafi,
                hijriOffset: _hijriOffset,
                cities: cities,
                selectedCity: city,
                onCityChanged:
                    (selected) => _confirmPrayerLocation(selected, lang),
              ),
            );
            final beforeSuhoor = now.isBefore(prayers.fajr);
            final beforeIftar = now.isBefore(prayers.maghrib);
            final specialReading = specialDayReading(
              now: now,
              maghrib: prayers.maghrib,
              fajr: prayers.fajr,
              hijriOffset: _hijriOffset,
            );
            final specialHadith = specialReading?.hadith;
            final ramadanTarget =
                beforeSuhoor
                    ? prayers.fajr
                    : beforeIftar
                    ? prayers.maghrib
                    : tomorrow.fajr;
            final ramadanCountdownLabel =
                beforeSuhoor || !beforeIftar
                    ? (lang == 'bn'
                        ? 'সেহরির শেষ পর্যন্ত'
                        : lang == 'hi'
                        ? 'सहरी समाप्त होने तक'
                        : lang == 'ar'
                        ? 'حتى نهاية السحور'
                        : lang == 'ur'
                        ? 'سحری ختم ہونے تک'
                        : 'Until suhoor ends')
                    : (lang == 'bn'
                        ? 'ইফতার পর্যন্ত'
                        : lang == 'hi'
                        ? 'इफ़्तार तक'
                        : lang == 'ar'
                        ? 'حتى الإفطار'
                        : lang == 'ur'
                        ? 'افطار تک'
                        : 'Until iftar');
            final hijriDateLabel =
                lang == 'bn'
                    ? '${localizeDigits(hijriDate.day, 'bn')} ${hijriMonthsBn[hijriDate.month - 1]} ${localizeDigits(hijriDate.year, 'bn')} হিজরি'
                    : '${hijriDate.day} ${hijriMonthsAr[hijriDate.month - 1]} ${hijriDate.year} هـ';
            final gregorianDateLabel =
                lang == 'bn'
                    ? '${localizeDigits(now.day, 'bn')} ${gregorianMonthsBn[now.month - 1]} ${localizeDigits(now.year, 'bn')}'
                    : '${now.day} ${gregorianMonthsEn[now.month - 1]} ${now.year}';
            final banglaDateLabel =
                lang == 'bn'
                    ? '${s.digits(banglaDate.dayInt)} ${banglaDate.monthName} ${s.digits(banglaDate.yearInt)}'
                    : '${banglaDate.dayInt} ${banglaMonthsEn[banglaDate.monthInt - 1]} ${banglaDate.yearInt}';

            final todayKey =
                '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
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
            final savedPrayerKeys =
                (todayPrefs.getStringList('prayer_tracker_$todayKey') ?? [])
                    .where(validPrayerKeys.contains)
                    .toSet();
            final prayerDoneKeys =
                _homePrayerOverrideDateKey == todayKey
                    ? Set<String>.from(
                      _homePrayerDoneOverride ?? savedPrayerKeys,
                    )
                    : savedPrayerKeys;
            final prayerDone = prayerDoneKeys.length;
            final dailyAmalDone =
                (todayPrefs.getStringList('daily_amal_$todayKey') ?? [])
                    .where(validDailyAmalKeys.contains)
                    .toSet()
                    .length;
            final largeHeaderText =
                MediaQuery.textScalerOf(context).scale(13) >= 20;
            return SafeArea(
              top: false,
              child: ListView(
                key: const Key('home_main_scroll_view'),
                padding: EdgeInsets.zero,
                children: [
                  Container(
                    key: const Key('home_header_panel'),
                    padding: EdgeInsets.fromLTRB(
                      14,
                      MediaQuery.paddingOf(context).top + 7,
                      14,
                      4,
                    ),
                    decoration: const BoxDecoration(
                      color: Color(0xFF052C23),
                      image: DecorationImage(
                        image: AssetImage(
                          'assets/images/noor_emerald_mosque.webp',
                        ),
                        fit: BoxFit.cover,
                        alignment: Alignment.centerRight,
                        colorFilter: ColorFilter.mode(
                          Color(0x35052C23),
                          BlendMode.srcOver,
                        ),
                      ),
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            const Expanded(child: NoorBrandLockup()),
                            IconButton(
                              key: const Key('home_notification_settings'),
                              tooltip:
                                  lang == 'bn'
                                      ? 'নোটিফিকেশন সেটিংস'
                                      : lang == 'hi'
                                      ? 'सूचना सेटिंग्स'
                                      : lang == 'ar'
                                      ? 'إعدادات الإشعارات'
                                      : lang == 'ur'
                                      ? 'اطلاعات کی ترتیبات'
                                      : 'Notification settings',
                              icon: const Icon(
                                Icons.notifications_none_outlined,
                                color: AppColors.primaryText,
                              ),
                              onPressed: () {
                                ref
                                    .read(mainNavigationIndexProvider.notifier)
                                    .state = 4;
                                ref
                                    .read(moreNotificationJumpProvider.notifier)
                                    .state++;
                              },
                            ),
                            IconButton(
                              tooltip:
                                  lang == 'bn'
                                      ? 'সেটিংস'
                                      : lang == 'hi'
                                      ? 'सेटिंग्स'
                                      : lang == 'ar'
                                      ? 'الإعدادات'
                                      : lang == 'ur'
                                      ? 'ترتیبات'
                                      : 'Settings',
                              icon: const Icon(
                                Icons.settings_outlined,
                                color: AppColors.primaryText,
                              ),
                              onPressed:
                                  () =>
                                      ref
                                          .read(
                                            mainNavigationIndexProvider
                                                .notifier,
                                          )
                                          .state = 4,
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            InkWell(
                              key: const Key('home_open_prayer_calendar'),
                              onTap: () => _openPrayerCalendar(context),
                              borderRadius: BorderRadius.circular(16),
                              child: ConstrainedBox(
                                constraints: BoxConstraints(
                                  minHeight: 48,
                                  maxWidth:
                                      largeHeaderText
                                          ? math.min(
                                            115.0,
                                            MediaQuery.sizeOf(context).width *
                                                .38,
                                          )
                                          : double.infinity,
                                ),
                                child: CustomPaint(
                                  painter: const _HomeWeekdayPlaque(),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 13,
                                      vertical: 15,
                                    ),
                                    child: Text(
                                      weekdayLabel,
                                      textAlign: TextAlign.center,
                                      key: const Key('home_weekday'),
                                      style: const TextStyle(
                                        color: Color(0xFFFFF5DE),
                                        fontWeight: FontWeight.w900,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Container(
                              width: 1,
                              height: 41,
                              color: const Color(0x9AFFD878),
                              margin: const EdgeInsets.only(right: 7),
                            ),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  _HomeDateLine(
                                    icon: Icons.calendar_today_outlined,
                                    label: gregorianDateLabel,
                                    labelKey: const Key('home_gregorian_date'),
                                  ),
                                  _HomeDateLine(
                                    icon: Icons.dark_mode_outlined,
                                    label: hijriDateLabel,
                                    labelKey: const Key('home_hijri_date'),
                                  ),
                                  _HomeDateLine(
                                    icon: Icons.date_range_outlined,
                                    label: banglaDateLabel,
                                    labelKey: const Key('home_bangla_date'),
                                  ),
                                ],
                              ),
                            ),
                            // Keep the right-hand mosque clear of live controls.
                            if (!largeHeaderText) const SizedBox(width: 86),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    key: const Key('home_hijri_location_row'),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Row(
                      children: [
                        Expanded(
                          child: HijriMoonSightingNote(
                            key: const Key('home_hijri_moon_sighting'),
                            bengali: lang == 'bn',
                          ),
                        ),
                        if (!showRamadanHome) ...[
                          const SizedBox(width: 10),
                          InkWell(
                            key: const Key('home_location_dropdown'),
                            onTap: () => _choosePrayerLocation(lang),
                            child: SizedBox(
                              height: 48,
                              width: 97,
                              child: Center(
                                child: Container(
                                  key: const Key('home_location_chip'),
                                  height: 30,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                  ),
                                  decoration: _goldFrame(radius: 12),
                                  child: Row(
                                    children: [
                                      const Icon(
                                        Icons.place_outlined,
                                        color: Color(0xFFFFD878),
                                        size: 15,
                                      ),
                                      const SizedBox(width: 2),
                                      Expanded(
                                        child: Text(
                                          city.name(lang),
                                          key: const Key('home_location_name'),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: _dateStyle,
                                        ),
                                      ),
                                      const Icon(
                                        Icons.expand_more,
                                        color: AppColors.primaryText,
                                        size: 15,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (city.timeZone != null)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
                      child: Text(
                        lang == 'bn'
                            ? 'স্থানীয় সময়ে গণনা করা। স্থানীয় প্রকাশিত ওয়াক্তের সঙ্গে মিলিয়ে নিন।'
                            : lang == 'hi'
                            ? 'समय स्थानीय है। स्थानीय मस्जिद से पुष्टि करें।'
                            : lang == 'ar'
                            ? 'المواقيت بالتوقيت المحلي. تحقق منها في مسجدك.'
                            : lang == 'ur'
                            ? 'اوقات مقامی وقت کے مطابق ہیں۔ مقامی مسجد کے اوقات سے تصدیق کریں۔'
                            : 'Calculated in local time. Check against your local prayer timetable.',
                        style: const TextStyle(
                          color: AppColors.secondaryText,
                          fontSize: 11,
                        ),
                      ),
                    ),
                  ValueListenableBuilder<int>(
                    valueListenable: _prayerSlideIndex,
                    builder: (_, slide, _) => buildPrayerHero(slide),
                  ),

                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 12, 0),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            lang == 'bn'
                                ? 'নামাজের সময়সূচি'
                                : lang == 'hi'
                                ? 'नमाज़ का समय'
                                : lang == 'ar'
                                ? 'مواقيت الصلاة'
                                : lang == 'ur'
                                ? 'اوقات نماز'
                                : 'Prayer Times',
                            style: const TextStyle(
                              color: AppColors.primaryText,
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        PopupMenuButton<PrayerCalculation>(
                          tooltip: s.t('calculation_method'),
                          icon: const Icon(
                            Icons.tune,
                            color: AppColors.secondaryText,
                          ),
                          initialValue: options.method,
                          onSelected: (method) => _saveMethod(method, city),
                          itemBuilder:
                              (context) => [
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
                                if (city.countryCode != 'BD') ...[
                                  const PopupMenuItem(
                                    value: PrayerCalculation.ummAlQura,
                                    child: Text('Umm al-Qura'),
                                  ),
                                  const PopupMenuItem(
                                    value: PrayerCalculation.northAmerica,
                                    child: Text('North America'),
                                  ),
                                  const PopupMenuItem(
                                    value: PrayerCalculation.singapore,
                                    child: Text('Singapore'),
                                  ),
                                  const PopupMenuItem(
                                    value: PrayerCalculation.qatar,
                                    child: Text('Qatar'),
                                  ),
                                ],
                              ],
                        ),
                        PopupMenuButton<bool>(
                          tooltip: s.t('asr_method'),
                          icon: const Icon(
                            Icons.access_time,
                            color: AppColors.secondaryText,
                          ),
                          initialValue: options.hanafi,
                          onSelected: (hanafi) => _saveAsr(hanafi, city),
                          itemBuilder:
                              (context) => [
                                PopupMenuItem(
                                  value: true,
                                  child: Text(s.t('hanafi')),
                                ),
                                PopupMenuItem(
                                  value: false,
                                  child: Text(s.t('shafi')),
                                ),
                              ],
                        ),
                      ],
                    ),
                  ),
                  Container(
                    key: const Key('home_prayer_times_card'),
                    margin: const EdgeInsets.symmetric(horizontal: 12),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 3,
                      vertical: 0,
                    ),
                    child: Row(
                      children: [
                        for (final entry in todayEntries)
                          Expanded(
                            child: Builder(
                              builder: (context) {
                                final done = prayerDoneKeys.contains(entry.key);
                                final next = countdownPlan.items.any(
                                  (item) =>
                                      item.nameKey == entry.key &&
                                      item.statusKey == 'starts_in',
                                );
                                final icon = switch (entry.key) {
                                  'fajr' => Icons.wb_twilight,
                                  'dhuhr' => Icons.wb_sunny,
                                  'asr' => Icons.wb_sunny_outlined,
                                  'maghrib' => Icons.wb_twilight,
                                  _ => Icons.nightlight_round,
                                };
                                return Container(
                                  decoration: next ? _highlightPrayer() : null,
                                  child: Column(
                                    children: [
                                      IconButton(
                                        key: Key(
                                          'home_prayer_toggle_${entry.key}',
                                        ),
                                        constraints: const BoxConstraints(
                                          minWidth: 48,
                                          minHeight: 48,
                                        ),
                                        padding: EdgeInsets.zero,
                                        tooltip:
                                            done
                                                ? (lang == 'bn'
                                                    ? 'আদায় করা হয়েছে'
                                                    : lang == 'hi'
                                                    ? 'अदा की गई'
                                                    : lang == 'ar'
                                                    ? 'تمت الصلاة'
                                                    : lang == 'ur'
                                                    ? 'ادا ہو گئی'
                                                    : 'Marked complete')
                                                : (lang == 'bn'
                                                    ? 'নামাজ আদায় হয়েছে চিহ্নিত করুন'
                                                    : lang == 'hi'
                                                    ? 'नमाज़ अदा की गई दर्ज करें'
                                                    : lang == 'ar'
                                                    ? 'تسجيل أداء الصلاة'
                                                    : lang == 'ur'
                                                    ? 'نماز ادا ہونے کا نشان لگائیں'
                                                    : 'Mark prayer complete'),
                                        icon: DecoratedBox(
                                          decoration: const BoxDecoration(
                                            shape: BoxShape.circle,
                                            gradient: RadialGradient(
                                              center: Alignment(-.2, -.4),
                                              colors: [
                                                Color(0xFF247653),
                                                Color(0xFF074532),
                                              ],
                                            ),
                                            boxShadow: [
                                              BoxShadow(
                                                color: Color(0x50000000),
                                                blurRadius: 3,
                                                offset: Offset(0, 2),
                                              ),
                                            ],
                                          ),
                                          child: Padding(
                                            padding: const EdgeInsets.all(5),
                                            child: Icon(
                                              done ? Icons.check_circle : icon,
                                              size: 21,
                                              color:
                                                  done
                                                      ? AppColors.primaryAccent
                                                      : const Color(0xFFFFD878),
                                            ),
                                          ),
                                        ),
                                        onPressed:
                                            () => _togglePrayerFromHome(
                                              entry.key,
                                              prayerDoneKeys,
                                              todayKey,
                                            ),
                                      ),
                                      Text(
                                        s.t(entry.key),
                                        style: _dateStyle,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: Text(
                                          _withPeriod(entry.value, s),
                                          style: _dateStyle,
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                    ],
                                  ),
                                );
                              },
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (orderedCountdowns.length > 1)
                    ValueListenableBuilder<int>(
                      valueListenable: _prayerSlideIndex,
                      builder:
                          (_, slide, _) => _HomePrayerPagination(
                            page: slide % orderedCountdowns.length,
                            pageCount: orderedCountdowns.length,
                            lang: lang,
                          ),
                    ),
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: _goldFrame(radius: 20),
                    child: Row(
                      children: [
                        Expanded(
                          child: _HomeInfoChip(
                            key: const Key('home_sunrise_chip'),
                            icon: Icons.wb_sunny,
                            label:
                                lang == 'bn'
                                    ? 'সূর্যোদয়'
                                    : lang == 'hi'
                                    ? 'सूर्योदय'
                                    : lang == 'ar'
                                    ? 'الشروق'
                                    : lang == 'ur'
                                    ? 'طلوع آفتاب'
                                    : 'Sunrise',
                            value: _withPeriod(prayers.sunrise, s),
                          ),
                        ),
                        const SizedBox(
                          height: 22,
                          child: VerticalDivider(
                            width: 1,
                            color: Color(0xFFAF8A43),
                          ),
                        ),
                        Expanded(
                          child: _HomeInfoChip(
                            key: const Key('home_sunset_chip'),
                            icon: Icons.wb_twilight,
                            label:
                                lang == 'bn'
                                    ? 'সূর্যাস্ত'
                                    : lang == 'hi'
                                    ? 'सूर्यास्त'
                                    : lang == 'ar'
                                    ? 'الغروب'
                                    : lang == 'ur'
                                    ? 'غروب آفتاب'
                                    : 'Sunset',
                            value: _withPeriod(prayers.maghrib, s),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (isEid)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 8, 12, 5),
                      child: NoorDailyCard(
                        key: const Key('home_eid_greeting_card'),
                        title:
                            lang == 'bn'
                                ? 'ঈদ মোবারক'
                                : lang == 'hi'
                                ? 'ईद मुबारक'
                                : lang == 'ar'
                                ? 'عيد مبارك'
                                : lang == 'ur'
                                ? 'عید مبارک'
                                : 'Eid Mubarak',
                        text:
                            lang == 'bn'
                                ? 'ঈদের তারিখ স্থানীয় চাঁদ দেখা ও ঘোষণার ওপর নির্ভর করে।'
                                : 'The Eid date depends on local moon sighting and announcements.',
                        source: hijriDateLabel,
                        action:
                            lang == 'bn'
                                ? 'শুভেচ্ছা'
                                : lang == 'hi'
                                ? 'शुभकामना'
                                : lang == 'ar'
                                ? 'تهنئة'
                                : lang == 'ur'
                                ? 'مبارک باد'
                                : 'Greeting',
                        onOpen:
                            () => showDialog<void>(
                              context: context,
                              builder: (_) => EidGreetingDialog(language: lang),
                            ),
                      ),
                    ),
                  if (showRamadanHome) ...[
                    const SizedBox(height: 12),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: RamadanHomeCard(
                        day: hijriDate.month == 9 ? hijriDate.day : 0,
                        isRamadan: hijriDate.month == 9,
                        cityName: city.name(lang),
                        onLocationTap: () => _choosePrayerLocation(lang),
                        language: lang,
                        countdownLabel:
                            hijriDate.month == 9 ? ramadanCountdownLabel : null,
                        countdownValue:
                            hijriDate.month != 9
                                ? null
                                : ValueListenableBuilder<DateTime>(
                                  valueListenable: _liveClock,
                                  builder: (_, instant, _) {
                                    final local = prayerClock(
                                      instant,
                                      city.timeZone,
                                    );
                                    final countdown = _countdown(
                                      ramadanTarget.difference(local),
                                      s,
                                    );
                                    return RamadanCountdownText(
                                      countdown,
                                      key: const Key('home_ramadan_countdown'),
                                    );
                                  },
                                ),
                        suhoorTime: _withPeriod(
                          beforeIftar ? prayers.fajr : tomorrow.fajr,
                          s,
                        ),
                        iftarTime: _withPeriod(prayers.maghrib, s),
                        onTap: openRamadanCorner,
                        showFastingGuideLabel: true,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                      child: RamadanCalendarHomeTile(
                        language: lang,
                        onTap: openRamadanCorner,
                      ),
                    ),
                  ],
                  if (now.weekday == DateTime.friday)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
                      child: FridayHomeCard(
                        key: const Key('home_friday_card'),
                        bengali: lang == 'bn',
                        ramadan: hijriDate.month == 9,
                        onDarud:
                            () => _openTool(
                              context,
                              FridayDarudScreen(bengali: lang == 'bn'),
                            ),
                        onKahf:
                            () => _openTool(
                              context,
                              FridayKahfReader(language: lang),
                            ),
                      ),
                    ),
                  // The shortcut and its target are laid out together so
                  // that even a far-off dashboard can be scrolled into view.
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
                        child: _HomeSectionSurface(
                          key: const Key('home_top_features_panel'),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  const Expanded(
                                    child: Divider(color: Color(0xFFAF8A43)),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                    ),
                                    child: Text(
                                      lang == 'bn'
                                          ? 'টপ ফিচার'
                                          : lang == 'hi'
                                          ? 'मुख्य सुविधाएँ'
                                          : lang == 'ar'
                                          ? 'أهم المزايا'
                                          : lang == 'ur'
                                          ? 'اہم خصوصیات'
                                          : 'Top Features',
                                      style: _goldText.copyWith(fontSize: 17),
                                    ),
                                  ),
                                  const Expanded(
                                    child: Divider(color: Color(0xFFAF8A43)),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 3),
                              GridView(
                                key: const Key('home_feature_grid'),
                                padding: EdgeInsets.zero,
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                gridDelegate:
                                    SliverGridDelegateWithFixedCrossAxisCount(
                                      crossAxisCount:
                                          MediaQuery.textScalerOf(
                                                    context,
                                                  ).scale(12) >=
                                                  19
                                              ? 2
                                              : 3,
                                      mainAxisExtent: math.max(
                                        48.0,
                                        MediaQuery.textScalerOf(
                                              context,
                                            ).scale(12) *
                                            2.55,
                                      ),
                                      mainAxisSpacing: 4,
                                      crossAxisSpacing: 6,
                                    ),
                                children: <Widget>[
                                  _HomeCircleFeature(
                                    key: const Key('home_feature_quran'),
                                    title:
                                        lang == 'bn'
                                            ? 'কুরআন'
                                            : lang == 'hi'
                                            ? 'क़ुरआन'
                                            : lang == 'ar'
                                            ? 'القرآن'
                                            : lang == 'ur'
                                            ? 'قرآن'
                                            : 'Quran',
                                    icon: Icons.menu_book_rounded,
                                    onTap:
                                        () =>
                                            ref
                                                .read(
                                                  mainNavigationIndexProvider
                                                      .notifier,
                                                )
                                                .state = 2,
                                  ),
                                  _HomeCircleFeature(
                                    key: const Key('home_feature_prayer'),
                                    title:
                                        lang == 'bn'
                                            ? 'নামাজ'
                                            : lang == 'hi'
                                            ? 'नमाज़'
                                            : lang == 'ar'
                                            ? 'الصلاة'
                                            : lang == 'ur'
                                            ? 'نماز'
                                            : 'Prayer',
                                    icon: Icons.mosque_outlined,
                                    onTap:
                                        () => _scrollToWorshipGuide(
                                          _prayerGuideAnchor,
                                        ),
                                  ),
                                  _HomeCircleFeature(
                                    key: const Key('home_feature_names'),
                                    title:
                                        lang == 'bn'
                                            ? 'আল্লাহর ৯৯ নাম'
                                            : lang == 'hi'
                                            ? 'अल्लाह के ९९ नाम'
                                            : lang == 'ar'
                                            ? 'أسماء الله الحسنى'
                                            : lang == 'ur'
                                            ? 'اللہ کے ۹۹ نام'
                                            : '99 Names of Allah',
                                    icon: Icons.favorite_outline,
                                    onTap:
                                        () => _openTool(
                                          context,
                                          const IbadahToolsScreen(
                                            section: IbadahToolsSection.names,
                                          ),
                                        ),
                                  ),
                                  _HomeCircleFeature(
                                    key: const Key('home_feature_hadith'),
                                    title:
                                        lang == 'bn'
                                            ? 'হাদিস'
                                            : lang == 'hi'
                                            ? 'हदीस'
                                            : lang == 'ar'
                                            ? 'الحديث'
                                            : lang == 'ur'
                                            ? 'حدیث'
                                            : 'Hadith',
                                    icon: Icons.library_books_rounded,
                                    onTap:
                                        () => _openTool(
                                          context,
                                          const HadithDuaScreen(
                                            section: HadithDuaSection.hadith,
                                          ),
                                        ),
                                  ),
                                  _HomeCircleFeature(
                                    key: const Key('home_feature_sins'),
                                    title:
                                        lang == 'bn'
                                            ? 'গুনাহসমূহ'
                                            : lang == 'hi'
                                            ? 'गुनाहों की जानकारी'
                                            : lang == 'ar'
                                            ? 'دليل الذنوب'
                                            : lang == 'ur'
                                            ? 'گناہوں کی رہنمائی'
                                            : 'Guide to sins',
                                    icon: Icons.folder_open_outlined,
                                    onTap:
                                        () => _openTool(
                                          context,
                                          SinsGuideScreen(
                                            bengali: lang == 'bn',
                                          ),
                                        ),
                                  ),
                                  _HomeCircleFeature(
                                    key: const Key('home_feature_dua'),
                                    title:
                                        lang == 'bn'
                                            ? 'দোয়া'
                                            : lang == 'hi'
                                            ? 'दुआ'
                                            : lang == 'ar'
                                            ? 'الدعاء'
                                            : lang == 'ur'
                                            ? 'دعا'
                                            : 'Dua',
                                    icon: Icons.volunteer_activism_outlined,
                                    onTap:
                                        () => _openTool(
                                          context,
                                          const HadithDuaScreen(
                                            section: HadithDuaSection.dua,
                                          ),
                                        ),
                                  ),
                                  _HomeCircleFeature(
                                    key: const Key('home_feature_tahajjud'),
                                    title:
                                        lang == 'bn'
                                            ? 'তাহাজ্জুদ'
                                            : lang == 'hi'
                                            ? 'तहज्जुद'
                                            : lang == 'ar'
                                            ? 'التهجد'
                                            : lang == 'ur'
                                            ? 'تہجد'
                                            : 'Tahajjud',
                                    icon: Icons.nights_stay_rounded,
                                    onTap: () {
                                      final beforeFajr = now.isBefore(
                                        prayers.fajr,
                                      );
                                      final evening =
                                          beforeFajr ? yesterday : prayers;
                                      final dawn =
                                          beforeFajr
                                              ? prayers.fajr
                                              : tomorrow.fajr;
                                      final lastThird =
                                          DailyPrayerTimes.tahajjudStart(
                                            evening.maghrib,
                                            dawn,
                                          );
                                      _openTool(
                                        context,
                                        TahajjudGuideScreen(
                                          bengali: lang == 'bn',
                                          city: city.name(lang),
                                          isha: _withPeriod(evening.isha, s),
                                          lastThird: _withPeriod(lastThird, s),
                                          fajr: _withPeriod(dawn, s),
                                        ),
                                      );
                                    },
                                  ),
                                  _HomeCircleFeature(
                                    key: const Key('home_feature_calendar'),
                                    title:
                                        lang == 'bn'
                                            ? 'ক্যালেন্ডার'
                                            : lang == 'hi'
                                            ? 'कैलेंडर'
                                            : lang == 'ar'
                                            ? 'التقويم'
                                            : lang == 'ur'
                                            ? 'کیلنڈر'
                                            : 'Calendar',
                                    icon: Icons.calendar_month_rounded,
                                    onTap: () => _openPrayerCalendar(context),
                                  ),
                                  _HomeCircleFeature(
                                    key: const Key('home_feature_bookmarks'),
                                    title:
                                        lang == 'bn'
                                            ? 'বুকমার্ক'
                                            : lang == 'hi'
                                            ? 'बुकमार्क'
                                            : lang == 'ar'
                                            ? 'المحفوظات'
                                            : lang == 'ur'
                                            ? 'محفوظ صفحات'
                                            : 'Bookmarks',
                                    icon: Icons.bookmark_rounded,
                                    onTap:
                                        () => _openTool(
                                          context,
                                          const SavedBookmarksScreen(),
                                        ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(12, 15, 12, 0),
                        child: NoorDailyAyah(
                          date: bangladeshDate,
                          language: lang,
                          specialDay: specialReading,
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(12, 13, 12, 0),
                        child:
                            specialHadith != null
                                ? NoorDailyCard(
                                  key: const Key('home_daily_hadith'),
                                  illustration:
                                      'assets/images/noor_hadith_lantern.webp',
                                  title:
                                      '${s.t('daily_hadith')} · ${specialReading!.label(lang)}',
                                  text:
                                      lang == 'bn'
                                          ? specialHadith.banglaTranslation
                                          : specialHadith.englishTranslation,
                                  source:
                                      '${specialHadith.source} · ${s.digits(specialHadith.reference)}',
                                  action:
                                      lang == 'bn'
                                          ? 'দেখুন'
                                          : lang == 'hi'
                                          ? 'देखें'
                                          : lang == 'ar'
                                          ? 'عرض'
                                          : lang == 'ur'
                                          ? 'دیکھیں'
                                          : 'View',
                                  onOpen:
                                      () => _openTool(
                                        context,
                                        HadithDetailScreen(
                                          hadith: specialHadith,
                                        ),
                                      ),
                                )
                                : hadithAsync.when(
                                  loading:
                                      () => const LinearProgressIndicator(),
                                  error: (_, __) => const SizedBox.shrink(),
                                  data: (list) {
                                    final eligible =
                                        list
                                            .where(
                                              (item) =>
                                                  item.verified &&
                                                  item.dailyEligible,
                                            )
                                            .toList();
                                    final short =
                                        eligible
                                            .where(
                                              (item) =>
                                                  item
                                                          .banglaTranslation
                                                          .runes
                                                          .length <=
                                                      115 &&
                                                  item
                                                          .englishTranslation
                                                          .runes
                                                          .length <=
                                                      125,
                                            )
                                            .toList();
                                    final daily =
                                        short.isNotEmpty ? short : eligible;
                                    if (daily.isEmpty) {
                                      return const SizedBox.shrink();
                                    }
                                    final item =
                                        daily[dailyHadithIndex(
                                          now,
                                          daily.length,
                                        )];
                                    return NoorDailyCard(
                                      key: const Key('home_daily_hadith'),
                                      illustration:
                                          'assets/images/noor_hadith_lantern.webp',
                                      title: s.t('daily_hadith'),
                                      text:
                                          lang == 'bn'
                                              ? item.banglaTranslation
                                              : item.englishTranslation,
                                      source:
                                          '${item.source} · ${s.digits(item.reference)}',
                                      action:
                                          lang == 'bn'
                                              ? 'দেখুন'
                                              : lang == 'hi'
                                              ? 'देखें'
                                              : lang == 'ar'
                                              ? 'عرض'
                                              : lang == 'ur'
                                              ? 'دیکھیں'
                                              : 'View',
                                      onOpen:
                                          () => _openTool(
                                            context,
                                            HadithDetailScreen(hadith: item),
                                          ),
                                    );
                                  },
                                ),
                      ),

                      Padding(
                        key: _prayerGuideAnchor,
                        padding: const EdgeInsets.fromLTRB(12, 15, 12, 0),
                        child: NoorWorshipGuideCards.prayer(language: lang),
                      ),
                      Padding(
                        key: _wuduGuideAnchor,
                        padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
                        child: NoorWorshipGuideCards.wudu(language: lang),
                      ),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 15, 12, 0),
                    child: _HomeSectionSurface(
                      key: const Key('home_trackers_dashboard'),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.insights_rounded,
                                color: Color(0xFFFFD878),
                                size: 21,
                              ),
                              const SizedBox(width: 7),
                              Flexible(
                                child: Text(
                                  lang == 'bn'
                                      ? 'আজকের ট্র্যাকার'
                                      : "Today's Trackers",
                                  style: _goldText.copyWith(fontSize: 17),
                                ),
                              ),
                              const SizedBox(width: 10),
                              const Expanded(
                                child: Divider(color: Color(0xFF95743B)),
                              ),
                            ],
                          ),
                          const SizedBox(height: 5),
                          LayoutBuilder(
                            builder: (context, constraints) {
                              final cards = <Widget>[
                                _HomeTrackerCard(
                                  key: const Key('home_prayer_tracker_card'),
                                  title:
                                      lang == 'bn'
                                          ? 'নামাজ ট্র্যাকার'
                                          : lang == 'hi'
                                          ? 'नमाज़ रिकॉर्ड'
                                          : lang == 'ar'
                                          ? 'سجل الصلاة'
                                          : lang == 'ur'
                                          ? 'نماز کا ریکارڈ'
                                          : 'Prayer Tracker',
                                  detail:
                                      lang == 'bn'
                                          ? '${s.digits('$prayerDone / 5')} সম্পন্ন'
                                          : '$prayerDone / 5 completed',
                                  done: prayerDone,
                                  total: 5,
                                  icon: Icons.mosque_rounded,
                                  accent: const Color(0xFFFFD878),
                                  onTap:
                                      () => _openTool(
                                        context,
                                        const IbadahToolsScreen(
                                          section: IbadahToolsSection.prayers,
                                        ),
                                      ),
                                ),
                                _HomeTrackerCard(
                                  key: const Key(
                                    'home_daily_amal_tracker_card',
                                  ),
                                  title:
                                      lang == 'bn'
                                          ? 'দৈনিক আমল'
                                          : lang == 'hi'
                                          ? 'रोज़ के अमल'
                                          : lang == 'ar'
                                          ? 'أعمال اليوم'
                                          : lang == 'ur'
                                          ? 'روزانہ اعمال'
                                          : 'Daily Amal',
                                  detail:
                                      lang == 'bn'
                                          ? '${s.digits('$dailyAmalDone / 6')} সম্পন্ন'
                                          : '$dailyAmalDone / 6 completed',
                                  done: dailyAmalDone,
                                  total: 6,
                                  icon: Icons.checklist_rounded,
                                  accent: const Color(0xFF87E8C3),
                                  onTap:
                                      () => _openTool(
                                        context,
                                        const IbadahToolsScreen(
                                          section: IbadahToolsSection.dailyAmal,
                                        ),
                                      ),
                                ),
                              ];
                              if (constraints.maxWidth < 292 ||
                                  MediaQuery.textScalerOf(context).scale(14) >
                                      19) {
                                return Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    cards.first,
                                    const Divider(
                                      height: 9,
                                      color: Color(0x706C8C75),
                                    ),
                                    cards.last,
                                  ],
                                );
                              }
                              return IntrinsicHeight(
                                child: Row(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    Expanded(child: cards.first),
                                    const VerticalDivider(
                                      width: 9,
                                      color: Color(0x706C8C75),
                                    ),
                                    Expanded(child: cards.last),
                                  ],
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 14, 12, 0),
                    child: NoorRatingCard(
                      key: const Key('home_rate_noor'),
                      bengali: lang == 'bn',
                      onEmeraldSurface: true,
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

class _MaghribMosqueArtwork extends StatelessWidget {
  const _MaghribMosqueArtwork(this.sky);

  final _PrayerSky sky;

  // Cool over-bright amber highlights in daylight, including the reflections.
  // The evening source is already warm; night keeps lamps warm and dims stone.
  ColorFilter get _lighting => switch (sky) {
    _PrayerSky.day => const ColorFilter.matrix([
      -.13, .30, .45, 0, 28,
      -.38, .88, .25, 0, 31,
      -.43, .54, .82, 0, 42,
      0, 0, 0, 1, 0,
    ]),
    _PrayerSky.afternoon => const ColorFilter.matrix([
      .30, .47, .20, 0, 12,
      -.28, .85, .35, 0, 23,
      -.41, .53, .81, 0, 32,
      0, 0, 0, 1, 0,
    ]),
    _PrayerSky.dawn => const ColorFilter.matrix([
      .44, .28, .13, 0, 3,
      -.05, .71, .17, 0, 7,
      -.09, .19, .77, 0, 16,
      0, 0, 0, 1, 0,
    ]),
    _PrayerSky.dusk => const ColorFilter.matrix([
      .97, 0, 0, 0, 0,
      0, .88, 0, 0, 0,
      0, 0, .81, 0, 0,
      0, 0, 0, 1, 0,
    ]),
    _PrayerSky.night => const ColorFilter.matrix([
      .88, 0, 0, 0, -12,
      .04, .71, 0, 0, -7,
      -.06, .08, .80, 0, 8,
      0, 0, 0, 1, 0,
    ]),
  };

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.fitHeight,
    alignment: Alignment.bottomRight,
    child: SizedBox(
      width: 1860,
      height: 846,
      child: ShaderMask(
        blendMode: BlendMode.dstIn,
        shaderCallback: (bounds) => const LinearGradient(
          colors: [Color(0x00000000), Color(0xFF000000)],
          stops: [0, .34],
        ).createShader(bounds),
        child: ClipPath(
          clipper: const _MaghribForegroundClipper(),
          child: ColorFiltered(
            colorFilter: _lighting,
            child: Image.asset(
              'assets/images/noor_maghrib.webp',
              key: const Key('prayer_scene_mosque'),
              fit: BoxFit.contain,
              excludeFromSemantics: true,
            ),
          ),
        ),
      ),
    ),
  );
}

class _MaghribForegroundClipper extends CustomClipper<Path> {
  const _MaghribForegroundClipper();

  @override
  Path getClip(Size size) => Path()
    ..moveTo(0, 748)
    ..quadraticBezierTo(505, 728, 697, 648)
    ..quadraticBezierTo(777, 581, 849, 573)
    ..quadraticBezierTo(910, 514, 986, 496)
    ..quadraticBezierTo(1036, 465, 1072, 493)
    ..lineTo(1085, 463)
    ..quadraticBezierTo(1117, 429, 1151, 436)
    ..quadraticBezierTo(1200, 453, 1231, 490)
    ..lineTo(1244, 408)
    ..lineTo(1242, 267)
    ..lineTo(1254, 193)
    ..lineTo(1267, 267)
    ..lineTo(1268, 396)
    ..lineTo(1286, 395)
    ..lineTo(1284, 228)
    ..lineTo(1299, 122)
    ..lineTo(1314, 228)
    ..lineTo(1314, 487)
    ..quadraticBezierTo(1330, 462, 1355, 451)
    ..lineTo(1360, 422)
    ..quadraticBezierTo(1391, 434, 1417, 423)
    ..lineTo(1417, 362)
    ..quadraticBezierTo(1432, 301, 1518, 274)
    ..lineTo(1535, 209)
    ..lineTo(1550, 270)
    ..quadraticBezierTo(1622, 301, 1650, 365)
    ..lineTo(1650, 416)
    ..lineTo(1667, 400)
    ..lineTo(1667, 220)
    ..lineTo(1683, 97)
    ..lineTo(1700, 220)
    ..lineTo(1700, 462)
    ..quadraticBezierTo(1729, 454, 1747, 475)
    ..lineTo(1757, 279)
    ..lineTo(1772, 169)
    ..lineTo(1787, 281)
    ..lineTo(1787, 401)
    ..quadraticBezierTo(1814, 368, 1838, 379)
    ..lineTo(1860, 365)
    ..lineTo(1860, 846)
    ..lineTo(0, 846)
    ..close();

  @override
  bool shouldReclip(covariant _MaghribForegroundClipper oldClipper) => false;
}

enum _PrayerSky { dawn, day, afternoon, dusk, night }

class _PrayerSkyPainter extends CustomPainter {
  const _PrayerSkyPainter(this.sky);

  final _PrayerSky sky;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final bounds = Offset.zero & size;
    final (upper, lower) = switch (sky) {
      _PrayerSky.dawn => (const Color(0xFF292550), const Color(0xFFB06353)),
      _PrayerSky.day => (const Color(0xFF1B658A), const Color(0xFF72BAD2)),
      _PrayerSky.afternoon => (
        const Color(0xFF694327),
        const Color(0xFFD3964D),
      ),
      _PrayerSky.dusk => (const Color(0xFF522442), const Color(0xFFCB5541)),
      _PrayerSky.night => (const Color(0xFF121C3E), const Color(0xFF304872)),
    };
    canvas.drawRect(
      bounds,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [upper, lower],
        ).createShader(bounds),
    );

    final h = size.height;
    final w = size.width;
    if (sky != _PrayerSky.night) {
      final cloud = Paint()..color = const Color(0x23FFF0D3);
      for (final (x, y, breadth) in [
        (.59, .31, .10),
        (.69, .39, .13),
      ]) {
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(w * x, h * y),
            width: w * breadth,
            height: h * .029,
          ),
          cloud,
        );
        canvas.drawOval(
          Rect.fromCenter(
            center: Offset(w * (x + breadth * .08), h * (y - .014)),
            width: w * breadth * .61,
            height: h * .038,
          ),
          cloud,
        );
      }
    }
    final distantBank = Path()
      ..moveTo(w * .33, h * .89)
      ..quadraticBezierTo(w * .45, h * .84, w * .52, h * .80)
      ..quadraticBezierTo(w * .57, h * .74, w * .62, h * .78)
      ..quadraticBezierTo(w * .67, h * .70, w * .73, h * .75)
      ..lineTo(w, h * .78)
      ..lineTo(w, h)
      ..lineTo(w * .33, h)
      ..close();
    canvas.drawPath(
      distantBank,
      Paint()..color = Color.lerp(lower, const Color(0xFF062A24), .69)!,
    );
    final trees = Paint()
      ..color = Color.lerp(upper, const Color(0xFF092E25), .82)!;
    for (final (x, y, treeHeight) in [
      (.55, .83, .064),
      (.59, .82, .087),
      (.625, .81, .055),
      (.66, .78, .093),
    ]) {
      final base = Offset(w * x, h * y);
      final tree = h * treeHeight;
      canvas.drawRect(
        Rect.fromLTWH(base.dx - .7, base.dy - tree * .68, 1.4, tree * .68),
        trees,
      );
      canvas.drawOval(
        Rect.fromCenter(
          center: base - Offset(0, tree * .74),
          width: tree * .88,
          height: tree * .75,
        ),
        trees,
      );
    }
    final radius = math.min(w, h) * .12;
    void glow(Offset at, double extent, Color color) {
      final area = Rect.fromCircle(center: at, radius: extent);
      canvas.drawCircle(
        at,
        extent,
        Paint()
          ..shader = RadialGradient(
            colors: [color, color.withValues(alpha: 0)],
          ).createShader(area),
      );
    }

    if (sky == _PrayerSky.night) {
      final at = Offset(w * .76, h * .23);
      glow(at, radius * 2.2, const Color(0x5597BCF4));
      final moon = Path()
        ..addOval(Rect.fromCircle(center: at, radius: radius));
      final cutout = Path()
        ..addOval(Rect.fromCircle(
          center: at + Offset(radius * .48, -radius * .34),
          radius: radius * .92,
        ));
      canvas.drawPath(
        Path.combine(PathOperation.difference, moon, cutout),
        Paint()..color = const Color(0xFFFFEDC0),
      );
      final star = Paint()..color = const Color(0xBFEAF5FF);
      for (final (x, y, r) in [
        (.53, .23, 1.4),
        (.82, .19, 1.2),
        (.92, .36, 1.4),
        (.88, .59, 1.0),
        (.56, .65, 1.1),
      ]) {
        canvas.drawCircle(Offset(w * x, h * y), r, star);
      }
    } else if (sky == _PrayerSky.day || sky == _PrayerSky.afternoon) {
      final daytime = sky == _PrayerSky.day;
      final at = Offset(w * (daytime ? .81 : .76), h * (daytime ? .18 : .31));
      glow(at, radius * 2.5, const Color(0x99FFE6A0));
      canvas.drawCircle(
        at,
        radius,
        Paint()
          ..color = (daytime
              ? const Color(0xFFFFF3AE)
              : const Color(0xFFFFD17A)),
      );
    } else {
      glow(
        Offset(w * .75, h * .90),
        h * .62,
        sky == _PrayerSky.dusk
            ? const Color(0xBFFF7044)
            : const Color(0xA5FFB982),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _PrayerSkyPainter oldDelegate) =>
      oldDelegate.sky != sky;
}

const _dateStyle = TextStyle(
  color: AppColors.primaryText,
  fontSize: 12,
  height: 1.25,
);
const _goldText = TextStyle(
  color: Color(0xFFFFD878),
  fontWeight: FontWeight.w800,
);

BoxDecoration _goldFrame({required double radius}) => BoxDecoration(
  borderRadius: BorderRadius.circular(radius),
  border: Border.all(color: const Color(0xFFAF8A43)),
  gradient: const LinearGradient(
    colors: [Color(0xFF14513D), Color(0xFF072E23)],
  ),
);

BoxDecoration _highlightPrayer() => _goldFrame(radius: 12).copyWith(
  border: Border.all(color: const Color(0xFFFFD56B), width: 1.2),
  gradient: const LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFF207757), Color(0xFF093627), Color(0xFF196445)],
  ),
  boxShadow: const [BoxShadow(color: Color(0x60FFCB43), blurRadius: 6)],
);

class _HomeSectionSurface extends StatelessWidget {
  const _HomeSectionSurface({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: const Color(0xBECAA55C), width: 1.2),
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF124234), Color(0xFF0A3127), Color(0xFF08291F)],
      ),
      boxShadow: const [
        BoxShadow(
          color: Color(0x5802140F),
          blurRadius: 9,
          offset: Offset(0, 4),
        ),
      ],
    ),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(8, 6, 8, 8),
      child: child,
    ),
  );
}

class _HomeDateLine extends StatelessWidget {
  const _HomeDateLine({
    required this.icon,
    required this.label,
    required this.labelKey,
  });

  final IconData icon;
  final String label;
  final Key labelKey;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(icon, size: 11, color: const Color(0xFFFFE9B4)),
      const SizedBox(width: 5),
      Expanded(child: Text(label, key: labelKey, style: _dateStyle)),
    ],
  );
}

/// The live prayer card uses phase-independent line slots. Every slide has
/// the same bounds at a given text scale, even with no subtitle or a long
/// translated prayer name. Keep text accessible instead of hard-coding a
/// height for the whole card.
class _HomePrayerHeroText extends StatelessWidget {
  const _HomePrayerHeroText({
    required this.status,
    required this.prayer,
    required this.time,
    required this.clock,
    required this.timeZone,
    required this.target,
    required this.strings,
    this.detail,
    this.remainingLabel,
  });

  final String status;
  final String prayer;
  final String time;
  final ValueListenable<DateTime> clock;
  final String? timeZone;
  final DateTime target;
  final AppStrings strings;
  final String? detail;
  final String? remainingLabel;

  @override
  Widget build(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    final statusHeight = scaler.scale(12) * 1.5;
    final nameHeight = scaler.scale(17) * 1.4 + 6;
    final timeHeight = scaler.scale(15) * 1.45;
    final durationHeight = scaler.scale(23) * 1.4;

    Widget line(double height, Widget child) => SizedBox(
      height: height,
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: child,
        ),
      ),
    );

    final statusText = Text(
      status,
      key: const Key('next_prayer_remaining_label'),
      style: _dateStyle,
    );
    final prayerBadge = Container(
      decoration: _goldFrame(radius: 15),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      child: Text(
        prayer,
        key: const Key('next_prayer_name'),
        style: _goldText.copyWith(fontSize: 17),
      ),
    );

    return Padding(
      padding: const EdgeInsets.fromLTRB(13, 9, 14, 9),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final stackHeading =
              constraints.maxWidth < 255 || scaler.scale(17) > 22;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (stackHeading) ...[
                line(statusHeight, statusText),
                const SizedBox(height: 2),
                line(nameHeight, prayerBadge),
              ] else
                line(
                  nameHeight,
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      statusText,
                      const SizedBox(width: 5),
                      prayerBadge,
                    ],
                  ),
                ),
              const SizedBox(height: 3),
              line(
                timeHeight,
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.access_time_rounded,
                      size: 14,
                      color: Color(0xFFEFCB77),
                    ),
                    const SizedBox(width: 5),
                    Text(
                      time,
                      style: const TextStyle(
                        color: AppColors.primaryText,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 4),
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: SizedBox(
                  width: 146,
                  height: 3,
                  child:
                      remainingLabel == null
                          ? null
                          : const Divider(height: 3, color: Color(0x9AFFD878)),
                ),
              ),
              if (detail ?? remainingLabel case final String label)
                line(statusHeight, Text(label, style: _dateStyle))
              else
                SizedBox(height: statusHeight),
              const SizedBox(height: 3),
              line(
                durationHeight,
                SizedBox(
                  width: scaler.scale(23) * 6.3,
                  child: ValueListenableBuilder<DateTime>(
                    valueListenable: clock,
                    builder:
                        (_, instant, _) => Text(
                          _HomeScreenState._countdown(
                            target.difference(prayerClock(instant, timeZone)),
                            strings,
                          ),
                          key: const Key('next_prayer_countdown'),
                          style: _goldText.copyWith(
                            fontSize: 23,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _HomePrayerPagination extends StatelessWidget {
  const _HomePrayerPagination({
    required this.page,
    required this.pageCount,
    required this.lang,
  });

  final int page;
  final int pageCount;
  final String lang;

  @override
  Widget build(BuildContext context) {
    final current = localizeDigits(page + 1, lang);
    final total = localizeDigits(pageCount, lang);
    return Semantics(
      key: const Key('home_prayer_pagination'),
      label:
          lang == 'bn'
              ? 'সময় গণনা: ${total}টির মধ্যে $current'
              : 'Prayer countdown: $current of $total',
      child: Padding(
        padding: const EdgeInsets.fromLTRB(0, 2, 0, 5),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 0; i < pageCount; i++)
              AnimatedContainer(
                key: ValueKey('home_prayer_page_$i'),
                duration:
                    MediaQuery.disableAnimationsOf(context)
                        ? Duration.zero
                        : const Duration(milliseconds: 230),
                width: i == page ? 13 : 6,
                height: 6,
                margin: const EdgeInsets.symmetric(horizontal: 2),
                decoration: BoxDecoration(
                  color:
                      i == page
                          ? const Color(0xFFFFD878)
                          : const Color(0xFF3B876B),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
          ],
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
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF176047), Color(0xFF073927)],
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 23, color: const Color(0xFFFFD878)),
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
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                value,
                maxLines: 1,
                style: const TextStyle(
                  color: AppColors.primaryText,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HomeTrackerCard extends StatelessWidget {
  final String title, detail;
  final IconData icon;
  final Color accent;
  final int done, total;
  final VoidCallback onTap;

  const _HomeTrackerCard({
    super.key,
    required this.title,
    required this.detail,
    required this.icon,
    required this.accent,
    required this.done,
    required this.total,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(17);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: radius,
        child: Padding(
          padding: const EdgeInsets.all(11),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Container(
                    width: 35,
                    height: 35,
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: .13),
                      border: Border.all(color: accent.withValues(alpha: .36)),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(icon, color: accent, size: 21),
                  ),
                  const Spacer(),
                  Icon(Icons.arrow_forward_rounded, color: accent, size: 16),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                title,
                style: const TextStyle(
                  color: Color(0xFFFFF6DF),
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                detail,
                style: TextStyle(
                  color: accent,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 9),
              ExcludeSemantics(
                child: Row(
                  children: List.generate(
                    total,
                    (index) => Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(
                          right: index == total - 1 ? 0 : 3,
                        ),
                        child: AnimatedContainer(
                          duration:
                              MediaQuery.disableAnimationsOf(context)
                                  ? Duration.zero
                                  : const Duration(milliseconds: 200),
                          height: 5,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(6),
                            color:
                                index < done
                                    ? accent
                                    : accent.withValues(alpha: .19),
                          ),
                        ),
                      ),
                    ),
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

/// Gold-thread angular flourish, kept out of the date row layout.
class _HomeWeekdayPlaque extends CustomPainter {
  const _HomeWeekdayPlaque();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    if (w < 24 || h < 20) return;
    final path =
        Path()
          ..moveTo(w / 2, 2)
          ..quadraticBezierTo(w * .61, 7, w * .70, 6)
          ..quadraticBezierTo(w * .80, 5, w * .83, h * .23)
          ..quadraticBezierTo(w * .92, h * .24, w * .92, h * .40)
          ..lineTo(w - 2, h * .50)
          ..lineTo(w * .92, h * .60)
          ..quadraticBezierTo(w * .92, h * .76, w * .83, h * .77)
          ..quadraticBezierTo(w * .80, h - 5, w * .70, h - 6)
          ..quadraticBezierTo(w * .61, h - 7, w / 2, h - 2)
          ..quadraticBezierTo(w * .39, h - 7, w * .30, h - 6)
          ..quadraticBezierTo(w * .20, h - 5, w * .17, h * .77)
          ..quadraticBezierTo(w * .08, h * .76, w * .08, h * .60)
          ..lineTo(2, h * .50)
          ..lineTo(w * .08, h * .40)
          ..quadraticBezierTo(w * .08, h * .24, w * .17, h * .23)
          ..quadraticBezierTo(w * .20, 5, w * .30, 6)
          ..quadraticBezierTo(w * .39, 7, w / 2, 2)
          ..close();
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0x7DFFD776)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    canvas.drawPath(
      path,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF206E4B), Color(0xFF053928), Color(0xFF0D4D32)],
        ).createShader(Offset.zero & size),
    );
    canvas.drawPath(
      path,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFEDAA), Color(0xFFD6A343), Color(0xFFFFEA98)],
        ).createShader(Offset.zero & size)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
    for (final y in [h * .20, h * .80]) {
      final center = Offset(w / 2, y);
      final ornament =
          Path()
            ..moveTo(center.dx, y - 1.9)
            ..lineTo(center.dx + 3.4, y)
            ..lineTo(center.dx, y + 1.9)
            ..lineTo(center.dx - 3.4, y)
            ..close();
      final gold = Paint()..color = const Color(0xB0F5D183);
      canvas.drawPath(ornament, gold);
      canvas.drawCircle(center.translate(-7, 0), .7, gold);
      canvas.drawCircle(center.translate(7, 0), .7, gold);
    }
  }

  @override
  bool shouldRepaint(covariant _HomeWeekdayPlaque oldDelegate) => false;
}

class _HomeCircleFeature extends StatelessWidget {
  const _HomeCircleFeature({
    super.key,
    required this.title,
    required this.icon,
    required this.onTap,
  });
  final String title;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(9);
    return Material(
      color: Colors.transparent,
      child: Ink(
        decoration: BoxDecoration(
          borderRadius: radius,
          border: Border.all(color: const Color(0xFF3C956D)),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF237A53), Color(0xFF11583A), Color(0xFF052C24)],
            stops: [0, .49, 1],
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x22000000),
              blurRadius: 4,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: Stack(
            fit: StackFit.expand,
            children: [
              const IgnorePointer(
                child: CustomPaint(painter: _HomeFeatureHighlight()),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    ExcludeSemantics(child: _HomeFeatureIcon(icon)),
                    const SizedBox(width: 5),
                    Flexible(
                      child: Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: _dateStyle.copyWith(
                          color: const Color(0xFFFFF3D8),
                          fontWeight: FontWeight.w700,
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

class _HomeFeatureIcon extends StatelessWidget {
  const _HomeFeatureIcon(this.icon);
  final IconData icon;
  @override
  Widget build(BuildContext context) {
    if (icon == Icons.fingerprint) {
      return const CustomPaint(
        size: Size.square(21),
        painter: _HomeBeadMotif(),
      );
    }
    if (icon == Icons.favorite_outline) {
      return const SizedBox(
        width: 23,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            'الله',
            textDirection: TextDirection.rtl,
            style: TextStyle(
              color: Color(0xFFFFDA80),
              fontWeight: FontWeight.w800,
              fontSize: 20,
              height: 1.05,
              shadows: [
                Shadow(
                  color: Color(0x70000000),
                  blurRadius: 2,
                  offset: Offset(0, 1),
                ),
              ],
            ),
          ),
        ),
      );
    }
    return ShaderMask(
      blendMode: BlendMode.srcIn,
      shaderCallback:
          (bounds) => const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFFFF0AD), Color(0xFFFFCF66), Color(0xFFE1AA40)],
          ).createShader(bounds),
      child: Icon(icon, color: Colors.white, size: 21),
    );
  }
}

class _HomeBeadMotif extends CustomPainter {
  const _HomeBeadMotif();
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * .45);
    final paint = Paint()..color = const Color(0xFFFFD36B);
    for (var i = 0; i < 15; i++) {
      final a = (i / 15) * math.pi * 2;
      canvas.drawCircle(
        center + Offset(math.cos(a) * 7.3, math.sin(a) * 7.3),
        1.3,
        paint,
      );
    }
    canvas.drawCircle(center.translate(0, 9.4), 1.55, paint);
    canvas.drawCircle(center.translate(0, 11.3), .85, paint);
  }

  @override
  bool shouldRepaint(covariant _HomeBeadMotif oldDelegate) => false;
}

class _HomeFeatureHighlight extends CustomPainter {
  const _HomeFeatureHighlight();
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    if (w < 20) return;
    final bounds = Offset.zero & size;
    final light =
        Paint()
          ..strokeWidth = .9
          ..shader = const LinearGradient(
            colors: [Color(0x00FFE1A0), Color(0x88FAD886), Color(0x00FFE1A0)],
          ).createShader(bounds);
    canvas.drawLine(const Offset(8, 1), Offset(w - 8, 1), light);
    final star = Path();
    final center = Offset(w - 14, size.height / 2);
    for (var i = 0; i < 16; i++) {
      final a = math.pi * i / 8;
      final radius = i.isEven ? 11.0 : 6.4;
      final point = center + Offset(math.cos(a) * radius, math.sin(a) * radius);
      if (i == 0) {
        star.moveTo(point.dx, point.dy);
      } else {
        star.lineTo(point.dx, point.dy);
      }
    }
    star.close();
    canvas.drawPath(
      star,
      Paint()
        ..color = const Color(0x22B5E7BF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = .7,
    );
  }

  @override
  bool shouldRepaint(covariant _HomeFeatureHighlight oldDelegate) => false;
}
