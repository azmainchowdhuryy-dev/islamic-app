import '../../../shared/widgets/noor_season_panel.dart';
import '../../../core/localization/season.dart';
import '../../ramadan/screens/season_tools.dart';
import '../../ramadan/screens/ramadan_journal.dart';
import '../../quran/screens/short_surahs_screen.dart' show KhatamScreen;
import '../../../core/localization/noori_labels.dart';
import 'home_preferences.dart';
import '../../../core/services/app_health.dart';
import '../models/prayer_location_preferences.dart';
import '../widgets/prayer_location_screen.dart';
import '../../../core/time/prayer_clock.dart';

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show ValueNotifier, ValueListenable;

import 'package:material_ui/material_ui.dart';
import 'package:islamic_app/shared/widgets/noori_text.dart';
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

part 'prayer_sky.dart';
part 'home_countdown.dart';
part 'home_components.dart';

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
    ref.listenManual<int>(
      mainNavigationIndexProvider,
      (_, next) => _setActive(next == 0),
    );
    _setActive(ref.read(mainNavigationIndexProvider) == 0);
  }

  void _setActive(bool active) {
    _clock?.cancel();
    _prayerSlideTimer?.cancel();
    final state = WidgetsBinding.instance.lifecycleState;
    if (!active || (state != null && state != AppLifecycleState.resumed))
      return;
    final clock = ref.read(appClockProvider);
    if (_clock != null) _tick(clock());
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
    _setActive(
      state == AppLifecycleState.resumed &&
          ref.read(mainNavigationIndexProvider) == 0,
    );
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
            title: NooriText(
              bn ? 'এই লোকেশনটি সেট করতে চান?' : 'Set this location?',
            ),
            content: NooriText(
              bn
                  ? '${selected.name(language)} আপনার প্রোফাইল ও হোমের নামাজের সময়সূচিতে সেট হবে।'
                  : '${selected.name(language)} will be saved to your profile and used for prayer times on Home.',
            ),
            actions: [
              TextButton(
                key: const Key('home_cancel_profile_location'),
                onPressed: () => Navigator.of(context).pop(false),
                child: NooriText(bn ? 'না, আগেরটাই থাক' : 'No, keep current'),
              ),
              FilledButton(
                key: const Key('home_save_profile_location'),
                onPressed: () => Navigator.of(context).pop(true),
                child: NooriText(bn ? 'হ্যাঁ, সেট করুন' : 'Yes, set location'),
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
    final easy = ref.watch(easyProvider);
    ref.watch(layoutRevision);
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
                child: NooriText(
                  s.t('prayer_error'),
                  style: const TextStyle(color: AppColors.primaryText),
                ),
              ),
          data: (cities) {
            AppHealth.ready();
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
            final pinned = todayEntries.firstWhere(
              (e) => fivePrayers.contains(e.key) && e.value.isAfter(now),
              orElse: () => MapEntry('fajr', tomorrow.fajr),
            );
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
                    : extraLabel(lang, weekdaysEn[now.weekday - 1]);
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
            final upcoming =
                hijriDate.month == 8 ||
                        hijriDate.month == 7 && hijriDate.day >= 29
                    ? ramadanStart(
                      bangladeshDate,
                      _hijriOffset,
                    )?.difference(prayerDate(bangladeshDate)).inDays
                    : null;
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
            final lastEvening =
                hijriDate.month == 9 &&
                tomorrowHijriDate.month != 9 &&
                !beforeIftar;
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
                MediaQuery.textScalerOf(context).scale(13) >= 15.5 ||
                MediaQuery.sizeOf(context).width < 355;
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
                                    child: UiCaption(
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
                                        child: FittedBox(
                                          fit: BoxFit.scaleDown,
                                          alignment: Alignment.centerLeft,
                                          child: NooriText(
                                            city.name(lang),
                                            key: const Key(
                                              'home_location_name',
                                            ),
                                            style: _dateStyle,
                                          ),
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
                      child: NooriText(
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
                    builder:
                        (context, slide, _) => _buildCountdown(
                          context,
                          orderedCountdowns[slide % orderedCountdowns.length],
                          s,
                          prayers,
                          tomorrow,
                          clock: _liveClock,
                          timeZone: city.timeZone,
                          format: _withPeriod,
                        ),
                  ),

                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 12, 0),
                    child: Row(
                      children: [
                        Expanded(
                          child: _PrayerScheduleHeading(
                            title:
                                lang == 'bn'
                                    ? 'নামাজের সময়সূচি'
                                    : lang == 'hi'
                                    ? 'नमाज़ का समय'
                                    : lang == 'ar'
                                    ? 'مواقيت الصلاة'
                                    : lang == 'ur'
                                    ? 'اوقات نماز'
                                    : 'Prayer Times',
                            label:
                                pinned.value == tomorrow.fajr
                                    ? '${s.t("next_prayer")} · ${uiLabel(lang, "Tomorrow")}'
                                    : s.t('next_prayer'),
                            upcoming:
                                '${s.t(pinned.key)}  ${_withPeriod(pinned.value, s)}',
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
                                  child: NooriText(s.t('karachi')),
                                ),
                                PopupMenuItem(
                                  value: PrayerCalculation.muslimWorldLeague,
                                  child: NooriText(s.t('mwl')),
                                ),
                                PopupMenuItem(
                                  value: PrayerCalculation.egyptian,
                                  child: NooriText(s.t('egypt')),
                                ),
                                PopupMenuItem(
                                  value: PrayerCalculation.dubai,
                                  child: NooriText(s.t('dubai')),
                                ),
                                if (city.countryCode != 'BD') ...[
                                  const PopupMenuItem(
                                    value: PrayerCalculation.ummAlQura,
                                    child: NooriText('Umm al-Qura'),
                                  ),
                                  const PopupMenuItem(
                                    value: PrayerCalculation.northAmerica,
                                    child: NooriText('North America'),
                                  ),
                                  const PopupMenuItem(
                                    value: PrayerCalculation.singapore,
                                    child: NooriText('Singapore'),
                                  ),
                                  const PopupMenuItem(
                                    value: PrayerCalculation.qatar,
                                    child: NooriText('Qatar'),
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
                                  child: NooriText(s.t('hanafi')),
                                ),
                                PopupMenuItem(
                                  value: false,
                                  child: NooriText(s.t('shafi')),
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
                                      Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 2,
                                        ),
                                        child: FittedBox(
                                          fit: BoxFit.scaleDown,
                                          child: NooriText(
                                            s.t(entry.key),
                                            style: _dateStyle,
                                          ),
                                        ),
                                      ),
                                      Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 3,
                                        ),
                                        child: FittedBox(
                                          fit: BoxFit.scaleDown,
                                          child: NooriText(
                                            _withPeriod(entry.value, s),
                                            style: _dateStyle,
                                          ),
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
                  if (upcoming != null && upcoming > 1 && upcoming <= 30)
                    NoorSeasonPanel(
                      featured: true,
                      margin: const EdgeInsets.fromLTRB(12, 12, 12, 0),

                      child: ListTile(
                        key: const Key('prepare_ramadan'),
                        onTap: openRamadanCorner,
                        leading: const Icon(
                          Icons.nightlight_round,
                          color: Color(0xfff1d594),
                        ),
                        trailing: const Icon(
                          Icons.chevron_right,
                          color: Colors.white,
                        ),
                        title: UiCaption(
                          lang == 'bn'
                              ? 'রমজান আসতে প্রায় ${s.digits(upcoming)} দিন'
                              : "${season(lang, 'Ramadan')} ≈ ${s.digits(upcoming)} ${season(lang, 'days')}",
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        subtitle: UiCaption(
                          lang == 'bn'
                              ? 'ক্যালেন্ডার, শেয়ার ও রিমাইন্ডার'
                              : season(lang, 'Calendar, sharing and reminders'),
                          style: const TextStyle(color: Color(0xffceecdf)),
                        ),
                      ),
                    ),
                  if (hijriDate.month == 10)
                    ShawwalCard(
                      key: ValueKey(hijriDate.year),
                      prefs: ref.read(sharedPrefsProvider),
                      year: hijriDate.year,
                      day: hijriDate.day,
                      lang: lang,
                    ),
                  if (hijriDate.month == 10 && hijriDate.day <= 7)
                    NoorSeasonPanel(
                      margin: const EdgeInsets.fromLTRB(12, 0, 12, 10),
                      child: ListTile(
                        trailing: const Icon(Icons.chevron_right),
                        leading: const Icon(Icons.menu_book),
                        title: UiCaption(
                          lang == 'bn'
                              ? 'শাওয়ালেও কুরআন পড়া চালিয়ে যান'
                              : season(lang, 'Continue reading in Shawwal'),
                        ),
                        onTap:
                            () => Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => const KhatamScreen(),
                              ),
                            ),
                      ),
                    ),
                  if (hijriDate.month == 10)
                    NoorSeasonPanel(
                      margin: const EdgeInsets.fromLTRB(12, 0, 12, 10),
                      child: ListTile(
                        trailing: const Icon(Icons.chevron_right),
                        leading: const Icon(Icons.calendar_month),
                        title: UiCaption(
                          lang == 'bn'
                              ? 'রমজানের ব্যক্তিগত হিসাব'
                              : season(lang, 'Ramadan summary'),
                        ),
                        onTap: () {
                          final last = prayerDate(
                            bangladeshDate,
                            -hijriDate.day,
                          );
                          final days = ramadanHijri(last, _hijriOffset).day;
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder:
                                  (_) => RamadanJournal(
                                    prefs: ref.read(sharedPrefsProvider),
                                    first: prayerDate(last, 1 - days),
                                    days: days,
                                    lang: lang,
                                    city: city.id,
                                    finished: true,
                                  ),
                            ),
                          );
                        },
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
                            hijriDate.month == 9 && !lastEvening
                                ? ramadanCountdownLabel
                                : null,
                        countdownValue:
                            hijriDate.month != 9 || lastEvening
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
                        suhoorTime: _withPeriod(prayers.fajr, s),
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
                              LayoutBuilder(
                                builder:
                                    (context, space) => Row(
                                      children: [
                                        const Expanded(
                                          child: Divider(
                                            color: Color(0xFFAF8A43),
                                          ),
                                        ),
                                        ConstrainedBox(
                                          constraints: BoxConstraints(
                                            maxWidth: space.maxWidth * .9,
                                          ),
                                          child: Padding(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 12,
                                            ),
                                            child: NooriText(
                                              lang == 'bn'
                                                  ? 'টপ ফিচার'
                                                  : lang == 'hi'
                                                  ? 'मुख्य सुविधाएँ'
                                                  : lang == 'ar'
                                                  ? 'أهم المزايا'
                                                  : lang == 'ur'
                                                  ? 'اہم خصوصیات'
                                                  : extensionLocales.contains(
                                                    lang,
                                                  )
                                                  ? extraLabel(
                                                    lang,
                                                    'Top Features',
                                                  )
                                                  : 'Top Features',
                                              textAlign: TextAlign.center,
                                              style: _goldText.copyWith(
                                                fontSize: 17,
                                              ),
                                            ),
                                          ),
                                        ),
                                        const Expanded(
                                          child: Divider(
                                            color: Color(0xFFAF8A43),
                                          ),
                                        ),
                                      ],
                                    ),
                              ),
                              const SizedBox(height: 3),
                              GridView(
                                key: const Key('home_feature_grid'),
                                padding: EdgeInsets.zero,
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                gridDelegate:
                                    SliverGridDelegateWithFixedCrossAxisCount(
                                      crossAxisCount: 3,
                                      mainAxisExtent:
                                          homeFeatureStacked(context, easy)
                                              ? math.max(
                                                easy ? 94.0 : 82.0,
                                                36 +
                                                    MediaQuery.textScalerOf(
                                                          context,
                                                        ).scale(12) *
                                                        4.0,
                                              )
                                              : math.max(
                                                52.0,
                                                MediaQuery.textScalerOf(
                                                      context,
                                                    ).scale(12) *
                                                    3.35,
                                              ),
                                      mainAxisSpacing: 4,
                                      crossAxisSpacing: 6,
                                    ),
                                children: arrangeHome(
                                  <Widget>[
                                    _HomeCircleFeature(
                                      key: const Key('home_feature_quran'),
                                      stacked: homeFeatureStacked(
                                        context,
                                        easy,
                                      ),
                                      title:
                                          lang == 'bn'
                                              ? 'কুরআন'
                                              : lang == 'hi'
                                              ? 'क़ुरआन'
                                              : lang == 'ar'
                                              ? 'القرآن'
                                              : lang == 'ur'
                                              ? 'قرآن'
                                              : extensionLocales.contains(lang)
                                              ? extraLabel(lang, 'Quran')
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
                                      stacked: homeFeatureStacked(
                                        context,
                                        easy,
                                      ),
                                      title:
                                          lang == 'bn'
                                              ? 'নামাজ'
                                              : lang == 'hi'
                                              ? 'नमाज़'
                                              : lang == 'ar'
                                              ? 'الصلاة'
                                              : lang == 'ur'
                                              ? 'نماز'
                                              : extensionLocales.contains(lang)
                                              ? extraLabel(lang, 'Prayer')
                                              : 'Prayer',
                                      icon: Icons.mosque_outlined,
                                      onTap:
                                          () => _scrollToWorshipGuide(
                                            _prayerGuideAnchor,
                                          ),
                                    ),
                                    _HomeCircleFeature(
                                      key: const Key('home_feature_names'),
                                      stacked: homeFeatureStacked(
                                        context,
                                        easy,
                                      ),
                                      title:
                                          lang == 'bn'
                                              ? 'আল্লাহর ৯৯ নাম'
                                              : lang == 'hi'
                                              ? 'अल्लाह के ९९ नाम'
                                              : lang == 'ar'
                                              ? 'أسماء الله الحسنى'
                                              : lang == 'ur'
                                              ? 'اللہ کے ۹۹ نام'
                                              : extensionLocales.contains(lang)
                                              ? extraLabel(lang, '99 names')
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
                                      stacked: homeFeatureStacked(
                                        context,
                                        easy,
                                      ),
                                      title:
                                          lang == 'bn'
                                              ? 'হাদিস'
                                              : lang == 'hi'
                                              ? 'हदीस'
                                              : lang == 'ar'
                                              ? 'الحديث'
                                              : lang == 'ur'
                                              ? 'حدیث'
                                              : extensionLocales.contains(lang)
                                              ? extraLabel(lang, 'Hadith')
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
                                      stacked: homeFeatureStacked(
                                        context,
                                        easy,
                                      ),
                                      title:
                                          lang == 'bn'
                                              ? 'গুনাহসমূহ'
                                              : lang == 'hi'
                                              ? 'गुनाहों की जानकारी'
                                              : lang == 'ar'
                                              ? 'دليل الذنوب'
                                              : lang == 'ur'
                                              ? 'گناہوں کی رہنمائی'
                                              : extensionLocales.contains(lang)
                                              ? extraLabel(lang, 'Sins')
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
                                      stacked: homeFeatureStacked(
                                        context,
                                        easy,
                                      ),
                                      title:
                                          lang == 'bn'
                                              ? 'দোয়া'
                                              : lang == 'hi'
                                              ? 'दुआ'
                                              : lang == 'ar'
                                              ? 'الدعاء'
                                              : lang == 'ur'
                                              ? 'دعا'
                                              : extensionLocales.contains(lang)
                                              ? extraLabel(lang, 'Dua')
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
                                      stacked: homeFeatureStacked(
                                        context,
                                        easy,
                                      ),
                                      title:
                                          lang == 'bn'
                                              ? 'তাহাজ্জুদ'
                                              : lang == 'hi'
                                              ? 'तहज्जुद'
                                              : lang == 'ar'
                                              ? 'التهجد'
                                              : lang == 'ur'
                                              ? 'تہجد'
                                              : extensionLocales.contains(lang)
                                              ? extraLabel(lang, 'Tahajjud')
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
                                            lastThird: _withPeriod(
                                              lastThird,
                                              s,
                                            ),
                                            fajr: _withPeriod(dawn, s),
                                          ),
                                        );
                                      },
                                    ),
                                    _HomeCircleFeature(
                                      key: const Key('home_feature_calendar'),
                                      stacked: homeFeatureStacked(
                                        context,
                                        easy,
                                      ),
                                      title:
                                          lang == 'bn'
                                              ? 'ক্যালেন্ডার'
                                              : lang == 'hi'
                                              ? 'कैलेंडर'
                                              : lang == 'ar'
                                              ? 'التقويم'
                                              : lang == 'ur'
                                              ? 'کیلنڈر'
                                              : extensionLocales.contains(lang)
                                              ? extraLabel(lang, 'Calendar')
                                              : 'Calendar',
                                      icon: Icons.calendar_month_rounded,
                                      onTap: () => _openPrayerCalendar(context),
                                    ),
                                    _HomeCircleFeature(
                                      key: const Key('home_feature_bookmarks'),
                                      stacked: homeFeatureStacked(
                                        context,
                                        easy,
                                      ),
                                      title:
                                          lang == 'bn'
                                              ? 'বুকমার্ক'
                                              : lang == 'hi'
                                              ? 'बुकमार्क'
                                              : lang == 'ar'
                                              ? 'المحفوظات'
                                              : lang == 'ur'
                                              ? 'محفوظ صفحات'
                                              : extensionLocales.contains(lang)
                                              ? extraLabel(lang, 'Bookmarks')
                                              : 'Bookmarks',
                                      icon: Icons.bookmark_rounded,
                                      onTap:
                                          () => _openTool(
                                            context,
                                            const SavedBookmarksScreen(),
                                          ),
                                    ),
                                  ],
                                  todayPrefs.getStringList('home_order'),
                                  todayPrefs.getStringList('home_hidden'),
                                ),
                              ),
                              if (featureKeys.every(
                                (key) =>
                                    (todayPrefs.getStringList('home_hidden') ??
                                            const <String>[])
                                        .contains(key),
                              ))
                                TextButton.icon(
                                  key: const Key('home_restore_shortcuts'),
                                  icon: const Icon(
                                    Icons.add_circle_outline,
                                    color: Color(0xFFFFD878),
                                  ),
                                  label: NooriText(
                                    layoutTitle(context),
                                    style: _goldText,
                                  ),
                                  onPressed:
                                      () => _openTool(
                                        context,
                                        const HomePreferences(),
                                      ),
                                ),
                            ],
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(12, 15, 12, 0),
                        child: NoorDailyAyah(
                          ramadanDay:
                              hijriDate.month == 9 ? hijriDate.day : null,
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
                                child: NooriText(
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
