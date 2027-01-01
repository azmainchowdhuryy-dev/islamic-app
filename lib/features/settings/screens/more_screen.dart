import '../../learning/library.dart';
import '../../learning/lessons.dart';
import 'reading_month.dart';
import '../../../shared/widgets/library_search.dart';
import '../../../core/localization/noori_labels.dart';
import 'health_panel.dart';
import '../../../core/services/first_run_language.dart';
import 'dart:async';
import 'noori_backup_panel.dart';
import 'prayer_tools.dart';
import 'amal_dashboard.dart';
import 'personal_reminders.dart';
import '../../bookmarks/screens/collections.dart';
import '../../home/screens/home_preferences.dart';
import '../../../shared/widgets/companion.dart';

import 'package:material_ui/material_ui.dart';
import 'package:islamic_app/shared/widgets/noori_text.dart';

import '../../../shared/widgets/noor_emerald_style.dart';
import '../../../shared/widgets/noor_rating_card.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../quran/screens/short_surahs_screen.dart' show QuranSources;
import '../../../core/database/app_database.dart';
import '../../home/models/home_city.dart';
import '../services/quran_activity_tracker.dart';

import '../../../core/localization/app_strings.dart';
import '../../../core/time/bangladesh_clock.dart';
import '../../../core/localization/bn_digits.dart';
import '../../../core/services/noor_notification_service.dart';
import '../../../core/services/friday_reminders.dart';
import '../../../core/services/prefs.dart';
import '../../../core/navigation/navigation_provider.dart';
import '../../../shared/widgets/islamic_logo_widget.dart';
import '../providers/settings_provider.dart';
import '../widgets/more_utility_panel.dart';
import 'logo_preview_screen.dart';
import 'personal_profile_screen.dart';
import '../models/noor_personal_profile.dart';
import '../../tools/screens/features_screen.dart';
import '../../home/models/prayer_location_preferences.dart';
import '../../home/widgets/prayer_location_screen.dart';
import '../../../core/time/prayer_clock.dart';
import '../../ramadan/screens/ramadan_corner_screen.dart';
import '../../ramadan/widgets/ramadan_dashboard_widgets.dart';
import '../../bookmarks/screens/saved_bookmarks_screen.dart';
import '../../auth/screens/account_screen.dart';
import '../../../core/services/noor_auth_service.dart';

class MoreScreen extends ConsumerStatefulWidget {
  const MoreScreen({super.key, this.active = true});

  // A standalone route is visible. Only the tab shell knows when it is hidden.
  final bool active;

  @override
  ConsumerState<MoreScreen> createState() => _MoreScreenState();
}

class _MoreScreenState extends ConsumerState<MoreScreen>
    with WidgetsBindingObserver {
  StreamSubscription<User?>? _accountSubscription;
  User? _accountUser;

  User? _currentAccount() {
    try {
      return NoorAuthService.instance.currentUser;
    } catch (_) {
      return null;
    }
  }

  void _stopAccountListener() {
    final subscription = _accountSubscription;
    _accountSubscription = null;
    if (subscription != null) unawaited(subscription.cancel());
  }

  void _startAccountListener() {
    if (_accountSubscription != null) return;
    _accountUser = _currentAccount();
    // A single-subscription async* stream must never be reused by a lazy
    // ListView child after it gets disposed and rebuilt during scrolling.
    // Own the subscription at screen level, independently of the login tile.
    _accountSubscription = NoorAuthService.instance.authStateChanges.listen(
      (user) {
        if (mounted && widget.active && _accountSubscription != null) {
          setState(() => _accountUser = user);
        }
      },
      onError: (Object error, StackTrace stack) {
        if (mounted && widget.active && _accountSubscription != null) {
          setState(() => _accountUser = _currentAccount());
        }
      },
    );
  }

  Future<Map<String, int>?>? _readingSummary;
  Future<int?>? _bookmarkTotal;

  // Create requests at explicit refresh points, not while a scroll child builds.
  Future<T?> _safeMetric<T>(Future<T> Function() load) async {
    try {
      return await load();
    } catch (_) {
      // The dashboard remains available when local storage is unavailable.
      return null;
    }
  }

  void _refreshProgress() {
    _readingSummary = _safeMetric(QuranActivityTracker.instance.summary);
    _bookmarkTotal = _safeMetric(AppDatabase.instance.bookmarkCount);
  }

  void _setActive(bool active) {
    _activityRefreshTimer?.cancel();
    final state = WidgetsBinding.instance.lifecycleState;
    if (!active || (state != null && state != AppLifecycleState.resumed)) {
      _stopAccountListener();
      return;
    }
    _startAccountListener();
    _refreshProgress();
    _activityRefreshTimer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(_refreshProgress);
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _setActive(state == AppLifecycleState.resumed && widget.active);
    if (mounted && state == AppLifecycleState.resumed && widget.active) {
      setState(() {});
    }
  }

  Timer? _activityRefreshTimer;
  late int _morningHour;
  late int _morningMinute;
  late int _eveningHour;
  late int _eveningMinute;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _setActive(widget.active);
    final prefs = ref.read(sharedPrefsProvider);
    _morningHour = prefs.getInt('adhkar_morning_hour') ?? 6;
    _morningMinute = prefs.getInt('adhkar_morning_minute') ?? 0;
    _eveningHour = prefs.getInt('adhkar_evening_hour') ?? 18;
    _eveningMinute = prefs.getInt('adhkar_evening_minute') ?? 0;
  }

  @override
  void didUpdateWidget(covariant MoreScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active != oldWidget.active) _setActive(widget.active);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _activityRefreshTimer?.cancel();
    _stopAccountListener();
    super.dispose();
  }

  Future<void> _setNotification(String key, bool value) async {
    if (value) {
      final granted =
          await NoorNotificationService.instance.requestPermission();
      if (!granted) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: NooriText(
                'নোটিফিকেশন অনুমতি না দিলে রিমাইন্ডার চালু হবে না।',
              ),
            ),
          );
        }
        return;
      }
    }
    final prefs = ref.read(sharedPrefsProvider);
    await prefs.setBool(key, value);
    ref.read(notificationSettingsRevisionProvider.notifier).state++;
    if (!mounted) return;
    await NoorNotificationService.instance.syncFromPreferences(prefs);
  }

  Future<void> _chooseReminderTime({required bool morning}) async {
    final initial = TimeOfDay(
      hour: morning ? _morningHour : _eveningHour,
      minute: morning ? _morningMinute : _eveningMinute,
    );
    final selected = await showTimePicker(
      context: context,
      initialTime: initial,
      helpText:
          morning ? 'সকালের রিমাইন্ডারের সময়' : 'সন্ধ্যার রিমাইন্ডারের সময়',
    );
    if (selected == null) return;

    final prefs = ref.read(sharedPrefsProvider);
    if (morning) {
      await prefs.setInt('adhkar_morning_hour', selected.hour);
      await prefs.setInt('adhkar_morning_minute', selected.minute);
    } else {
      await prefs.setInt('adhkar_evening_hour', selected.hour);
      await prefs.setInt('adhkar_evening_minute', selected.minute);
    }
    if (!mounted) return;
    setState(() {
      if (morning) {
        _morningHour = selected.hour;
        _morningMinute = selected.minute;
      } else {
        _eveningHour = selected.hour;
        _eveningMinute = selected.minute;
      }
    });
    ref.read(notificationSettingsRevisionProvider.notifier).state++;
    if (prefs.getBool('notifications_adhkar_enabled') ?? false) {
      await NoorNotificationService.instance.syncFromPreferences(prefs);
    }
  }

  String _timeLabel(int hour, int minute) {
    final period = hour >= 12 ? 'PM' : 'AM';
    final shownHour = hour % 12 == 0 ? 12 : hour % 12;
    final time =
        '${shownHour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';
    return '${localizeDigits(time, ref.read(settingsProvider).lang)} $period';
  }

  Future<void> _location() async {
    final prefs = ref.read(sharedPrefsProvider);
    final picked = await pickPrayerLocation(
      context,
      language: ref.read(settingsProvider).lang,
      selectedCityId: prefs.getString('home_city') ?? 'dhaka',
    );
    if (picked != null && mounted) {
      await prefs.setString('home_city', picked.id);
      if (!mounted) return;
      ref.read(homeCityRevisionProvider.notifier).state++;
      await NoorNotificationService.instance.syncFromPreferences(prefs);
      if (mounted) setState(() {});
    }
  }

  Future<void> _openPrivacyPolicy() async {
    final uri = Uri.parse(
      'https://github.com/azmainchowdhuryy-dev/islamic-app/blob/main/docs/PRIVACY_POLICY.md',
    );
    try {
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!opened && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: NooriText(
              ref.read(settingsProvider).lang == 'bn'
                  ? 'প্রাইভেসি পলিসি খোলা যায়নি।'
                  : 'Unable to open the Privacy Policy.',
            ),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: NooriText(
              ref.read(settingsProvider).lang == 'bn'
                  ? 'প্রাইভেসি পলিসি খোলা যায়নি।'
                  : 'Unable to open the Privacy Policy.',
            ),
          ),
        );
      }
    }
  }

  Future<void> _openAccountDeletionPage() async {
    final uri = Uri.parse(
      'https://github.com/azmainchowdhuryy-dev/islamic-app/blob/main/docs/DELETE_ACCOUNT.md',
    );
    try {
      final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!opened && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: NooriText(
              ref.read(settingsProvider).lang == 'bn'
                  ? 'অ্যাকাউন্ট মুছে ফেলার নির্দেশনা খোলা যায়নি।'
                  : 'Unable to open account deletion instructions.',
            ),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: NooriText(
              ref.read(settingsProvider).lang == 'bn'
                  ? 'অ্যাকাউন্ট মুছে ফেলার নির্দেশনা খোলা যায়নি।'
                  : 'Unable to open account deletion instructions.',
            ),
          ),
        );
      }
    }
  }

  Future<void> _contact() async {
    final bn = ref.read(settingsProvider).lang == 'bn';
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: const Color(0xFF123F32),
      builder:
          (ctx) => SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  title: UiCaption(
                    bn ? 'যোগাযোগ করুন' : 'Contact Us',
                    style: const TextStyle(
                      color: noorGold,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  subtitle: NooriText(
                    bn ? 'সমস্যা ও মতামত জানান' : 'Problems and feedback',
                    style: const TextStyle(color: noorIvory),
                  ),
                ),
                ListTile(
                  textColor: noorIvory,
                  iconColor: noorGold,
                  leading: const Icon(Icons.email),
                  title: const NooriText('azmain93@gmail.com'),
                  trailing: const Icon(Icons.copy),
                  onTap: () async {
                    await Clipboard.setData(
                      const ClipboardData(text: 'azmain93@gmail.com'),
                    );
                    if (ctx.mounted) Navigator.pop(ctx);
                  },
                ),
                ListTile(
                  textColor: noorIvory,
                  iconColor: noorGold,
                  leading: const Icon(Icons.phone),
                  title: const NooriText('+8801750888880'),
                  trailing: const Icon(Icons.copy),
                  onTap: () async {
                    await Clipboard.setData(
                      const ClipboardData(text: '+8801750888880'),
                    );
                    if (ctx.mounted) Navigator.pop(ctx);
                  },
                ),
              ],
            ),
          ),
    );
  }

  Future<void> _openAccount() async {
    await Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const AccountScreen()));
    if (mounted && widget.active) {
      setState(() {
        _accountUser = _currentAccount();
        _refreshProgress();
      });
    }
  }

  Widget _personalProfileEntry(String lang, SharedPreferences prefs) {
    final profile = NoorPersonalProfile.read(prefs);
    return Material(
      color: const Color(0xFF124632),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(19),
        side: const BorderSide(color: Color(0x84C5A65D)),
      ),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        key: const Key('more_personal_profile'),
        leading: const Icon(Icons.badge_outlined, color: noorGold),
        title: NooriText(
          uiLabel(lang, 'Personal profile'),
          style: const TextStyle(color: noorGold, fontWeight: FontWeight.w800),
        ),
        subtitle: NooriText(
          profile.name.isNotEmpty
              ? profile.name
              : uiLabel(lang, 'Name, madhhab and prayer location'),
          style: const TextStyle(color: noorIvory),
        ),
        trailing: const Icon(Icons.chevron_right_rounded, color: noorGold),
        onTap: () async {
          await Navigator.of(context).push<void>(
            MaterialPageRoute<void>(
              builder: (_) => const PersonalProfileScreen(),
            ),
          );
          if (mounted) setState(() {});
        },
      ),
    );
  }

  Widget _accountEntry(String lang) {
    final user = _accountUser;
    final name = noorAccountName(user);
    return DecoratedBox(
      decoration: noorPanel(radius: 16),
      child: ListTile(
        key: const Key('more_login'),
        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
        horizontalTitleGap: 8,
        leading: IconButton(
          key: const Key('more_logo_preview'),
          tooltip: lang == 'bn' ? 'নূরী লোগো দেখুন' : 'View Noori logo',
          onPressed:
              () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const LogoPreviewScreen(),
                ),
              ),
          icon: const ClipOval(child: IslamicAppLogo(size: 32)),
        ),
        title: NooriText(
          uiLabel(
            lang,
            user == null ? 'Sign in with Google' : 'Manage account',
          ),
          style: const TextStyle(
            color: noorIvory,
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
        subtitle:
            name == null
                ? null
                : NooriText(
                  name,
                  key: const Key('more_google_account_name'),
                  style: const TextStyle(color: noorGold),
                ),
        trailing: Icon(
          user == null ? Icons.login : Icons.manage_accounts_outlined,
          color: noorGold,
          size: 20,
        ),
        onTap: _openAccount,
      ),
    );
  }

  Widget _metricTile({
    Key? key,
    required String label,
    required String value,
    required IconData icon,
    VoidCallback? onTap,
  }) => Material(
    key: key,
    color: Colors.transparent,
    child: Ink(
      decoration: noorPanel(radius: 12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 10),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: noorGold, size: 23),
              const SizedBox(height: 4),
              UiCaption(
                label,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: noorIvory,
                  fontSize: 12,
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 3),
              UiCaption(
                value,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: noorGold,
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  Future<void> _openBookmarks() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const SavedBookmarksScreen()),
    );
    if (mounted) setState(_refreshProgress);
  }

  Widget _progressDashboard(SettingsState s) {
    final bn = s.lang == 'bn';
    return Container(
      key: const Key('more_progress_dashboard'),
      padding: const EdgeInsets.all(10),
      decoration: noorPanel(radius: 19, selected: true),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.bar_chart_rounded, color: noorGold),
              const SizedBox(width: 7),
              Expanded(
                child: UiCaption(
                  bn
                      ? 'আমার ইবাদতের অগ্রগতি'
                      : s.lang == 'hi'
                      ? 'मेरी गतिविधि'
                      : s.lang == 'ar'
                      ? 'نشاطي'
                      : s.lang == 'ur'
                      ? 'میری سرگرمی'
                      : 'My activity',
                  style: const TextStyle(
                    color: noorGold,
                    fontSize: 19,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          FutureBuilder<Map<String, int>?>(
            future: _readingSummary,
            builder: (context, snap) {
              final data = snap.data;
              return FutureBuilder<int?>(
                future: _bookmarkTotal,
                builder: (context, count) {
                  final today = data?['todayConfirmed'];
                  final streak = data?['currentStreak'];
                  final bookmarks = count.data;
                  return LayoutBuilder(
                    builder: (context, constraints) {
                      final useRow =
                          constraints.maxWidth >= 260 &&
                          MediaQuery.textScalerOf(context).scale(12) <= 16;
                      final tiles = <Widget>[
                        _metricTile(
                          key: const Key('today_quran_reading_card'),
                          label:
                              bn
                                  ? 'আজকের কুরআন পাঠ'
                                  : s.lang == 'hi'
                                  ? 'आज की तिलावत'
                                  : s.lang == 'ar'
                                  ? 'تلاوة اليوم'
                                  : s.lang == 'ur'
                                  ? 'آج کی تلاوت'
                                  : 'Today’s Quran reading',
                          value:
                              today == null
                                  ? '—'
                                  : '${AppStrings(s.lang).digits(today)} ${trN(context, "আয়াত", "ayahs", "आयतें", "آیات", "آيات")}',
                          icon: Icons.menu_book_rounded,
                          onTap:
                              () =>
                                  ref
                                      .read(
                                        mainNavigationIndexProvider.notifier,
                                      )
                                      .state = 2,
                        ),
                        _metricTile(
                          label:
                              bn
                                  ? 'ধারাবাহিক দিন'
                                  : s.lang == 'hi'
                                  ? 'लगातार दिन'
                                  : s.lang == 'ar'
                                  ? 'أيام متتالية'
                                  : s.lang == 'ur'
                                  ? 'مسلسل دن'
                                  : 'Current streak',
                          value:
                              streak == null
                                  ? '—'
                                  : '${localizeDigits(streak, s.lang)} ${bn ? 'দিন' : 'days'}',
                          icon: Icons.calendar_month_outlined,
                        ),
                        _metricTile(
                          key: const Key('saved_bookmarks_entry'),
                          label:
                              bn
                                  ? 'বুকমার্ক'
                                  : s.lang == 'hi'
                                  ? 'बुकमार्क'
                                  : s.lang == 'ar'
                                  ? 'المحفوظات'
                                  : s.lang == 'ur'
                                  ? 'محفوظ صفحات'
                                  : 'Bookmarks',
                          value:
                              bookmarks == null
                                  ? '—'
                                  : localizeDigits(bookmarks, s.lang),
                          icon: Icons.bookmark_outline,
                          onTap: _openBookmarks,
                        ),
                      ];
                      if (useRow) {
                        return IntrinsicHeight(
                          child: Row(
                            spacing: 6,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              for (final tile in tiles) Expanded(child: tile),
                            ],
                          ),
                        );
                      }
                      return Column(
                        spacing: 6,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: tiles,
                      );
                    },
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _toolRow({
    Key? key,
    required String title,
    required IconData icon,
    VoidCallback? onTap,
    bool illustrated = false,
  }) => Material(
    key: key,
    color: Colors.transparent,
    borderRadius: BorderRadius.circular(15),
    clipBehavior: Clip.antiAlias,
    child: Ink(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: const Color(0xFF519978)),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF205F46), Color(0xFF0B4230), Color(0xFF062C21)],
        ),
      ),
      child: Stack(
        children: [
          if (illustrated)
            Positioned(
              right: 2,
              bottom: 1,
              top: 1,
              width: 153,
              child: ExcludeSemantics(
                child: ShaderMask(
                  blendMode: BlendMode.dstIn,
                  shaderCallback:
                      (bounds) => const LinearGradient(
                        colors: [Colors.transparent, Colors.white],
                        stops: [0, .66],
                      ).createShader(bounds),
                  child: const DecoratedBox(
                    decoration: BoxDecoration(
                      image: DecorationImage(
                        image: AssetImage(
                          'assets/images/noor_emerald_mosque.webp',
                        ),
                        fit: BoxFit.cover,
                        alignment: Alignment.centerRight,
                        opacity: .57,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ListTile(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(15),
            ),
            leading: Icon(icon, color: noorGold, size: 28),
            title: UiCaption(
              title,
              style: const TextStyle(
                color: noorIvory,
                fontSize: 16,
                fontWeight: FontWeight.w800,
                shadows: [Shadow(color: Color(0xFF00281E), blurRadius: 4)],
              ),
            ),
            trailing: const Icon(Icons.chevron_right, color: noorGold),
            onTap: onTap,
          ),
        ],
      ),
    ),
  );

  Widget _ramadanEntry(SettingsState s, SharedPreferences prefs) {
    final cities =
        ref.watch(homeCitiesProvider).valueOrNull ?? const <HomeCity>[];
    final cityId = prefs.getString('home_city') ?? 'dhaka';
    final city =
        cities.where((item) => item.id == cityId).firstOrNull ??
        cities.firstOrNull;
    final options = city == null ? null : prayerSettingsFor(prefs, city);
    final hijriOffset =
        (prefs.getInt('hijri_offset') ?? 0).clamp(-1, 1).toInt();
    return RamadanCornerTeaser(
      key: const Key('more_ramadan_corner'),
      strings: ref.watch(stringsProvider),
      now: prayerClock(ref.watch(appClockProvider)(), city?.timeZone),
      hijriOffset: hijriOffset,
      district: city?.name(s.lang),
      onOpen:
          city == null
              ? null
              : () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder:
                      (_) => RamadanCornerScreen(
                        cityName: city.name(s.lang),
                        latitude: city.lat,
                        longitude: city.lng,
                        calculation: options!.method,
                        hanafi: options.hanafi,
                        hijriOffset: hijriOffset,
                        cities: cities,
                        selectedCity: city,
                        onCityChanged: (selected) async {
                          await prefs.setString('home_city', selected.id);
                          if (!mounted) return;
                          ref.read(homeCityRevisionProvider.notifier).state++;
                          await NoorNotificationService.instance
                              .syncFromPreferences(prefs);
                          if (mounted) setState(() {});
                        },
                      ),
                ),
              ),
    );
  }

  bool _utilityOpen = false;

  Future<void> _reportContentError(bool bn) async {
    final reference = TextEditingController();
    final detail = TextEditingController();
    final ready = await showDialog<bool>(
      context: context,
      builder:
          (context) => AlertDialog(
            title: NooriText(
              bn ? 'ধর্মীয় তথ্যের ভুল জানান' : 'Report a content error',
            ),
            content: SizedBox(
              width: 420,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    textDirection: writingDirection(
                      Localizations.localeOf(context).languageCode,
                    ),
                    controller: reference,
                    decoration: InputDecoration(
                      labelText:
                          bn
                              ? 'সূরা/আয়াত বা হাদিসের নম্বর'
                              : 'Surah/ayah or Hadith reference',
                    ),
                  ),
                  TextField(
                    textDirection: writingDirection(
                      Localizations.localeOf(context).languageCode,
                    ),
                    controller: detail,
                    maxLines: 3,
                    decoration: InputDecoration(
                      labelText:
                          bn ? 'কী ভুল মনে হচ্ছে' : 'What seems incorrect',
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: UiCaption(bn ? 'বাতিল' : 'Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: NooriText(bn ? 'রিপোর্ট শেয়ার করুন' : 'Share report'),
              ),
            ],
          ),
    );
    if (ready == true &&
        reference.text.trim().isNotEmpty &&
        detail.text.trim().isNotEmpty) {
      try {
        await SharePlus.instance.share(
          ShareParams(
            subject:
                bn
                    ? 'Noori কনটেন্ট সংশোধনের অনুরোধ'
                    : 'Noori content correction',
            text:
                'Noori content report' +
                String.fromCharCode(10) +
                'Reference: ' +
                reference.text.trim() +
                String.fromCharCode(10) +
                'Details: ' +
                detail.text.trim(),
          ),
        );
      } catch (_) {
        if (mounted)
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: NooriText(
                bn
                    ? 'রিপোর্ট শেয়ার করা যায়নি'
                    : 'Could not open the share sheet',
              ),
            ),
          );
      }
    }
    reference.dispose();
    detail.dispose();
  }

  Future<void> _openUtility(MoreUtility entry) async {
    if (!mounted || _utilityOpen) return;
    _utilityOpen = true;
    try {
      await Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          builder:
              (_) => Consumer(
                builder: (context, ref, _) {
                  final s = ref.watch(settingsProvider);
                  final n = ref.read(settingsProvider.notifier);
                  final t = ref.watch(stringsProvider).t;
                  final prefs = ref.read(sharedPrefsProvider);
                  final bn = s.lang == 'bn';
                  ref.watch(notificationSettingsRevisionProvider);
                  ref.watch(homeCityRevisionProvider);
                  final prayerEnabled =
                      prefs.getBool('notifications_prayer_enabled') ?? false;
                  final adhkarEnabled =
                      prefs.getBool('notifications_adhkar_enabled') ?? false;
                  return Theme(
                    data: _moreTheme(context),
                    child: MoreUtilityPage(
                      entry: entry,
                      bengali: bn,
                      sections: switch (entry) {
                        MoreUtility.settings => [
                          SwitchListTile(
                            title: UiCaption(
                              bn
                                  ? 'বড় লেখা'
                                  : s.lang == 'hi'
                                  ? 'बड़े अक्षर'
                                  : s.lang == 'ar'
                                  ? 'خط كبير'
                                  : s.lang == 'ur'
                                  ? 'بڑی تحریر'
                                  : 'Large text',
                            ),
                            value: s.fontScale >= 1.3,
                            onChanged:
                                (value) => n.setFontScale(value ? 1.35 : 1.0),
                          ),
                          const HealthPanel(),
                          NooriBackupPanel(
                            prefs: prefs,
                            bengali: bn,
                            onRestored: () {
                              n.reload();
                              ref
                                  .read(homeCityRevisionProvider.notifier)
                                  .state++;
                              ref
                                  .read(
                                    notificationSettingsRevisionProvider
                                        .notifier,
                                  )
                                  .state++;
                            },
                          ),
                          Column(
                            children: [
                              Consumer(
                                builder: (context, ref, _) {
                                  final cities = ref.watch(homeCitiesProvider);
                                  final id =
                                      prefs.getString('home_city') ?? 'dhaka';
                                  final name =
                                      cities.valueOrNull
                                          ?.where((x) => x.id == id)
                                          .firstOrNull
                                          ?.name(s.lang) ??
                                      'Dhaka';
                                  return ListTile(
                                    leading: const Icon(Icons.location_on),
                                    title: UiCaption(
                                      s.lang == 'bn'
                                          ? 'দেশ / শহর / জেলা'
                                          : s.lang == 'hi'
                                          ? 'देश, शहर या ज़िला'
                                          : s.lang == 'ar'
                                          ? 'البلد أو المدينة أو المنطقة'
                                          : s.lang == 'ur'
                                          ? 'ملک، شہر یا ضلع'
                                          : 'Country / city / district',
                                    ),
                                    subtitle: NooriText(name),
                                    onTap:
                                        cities.valueOrNull == null
                                            ? null
                                            : _location,
                                  );
                                },
                              ),
                              ListTile(
                                leading: const Icon(Icons.language),
                                title: NooriText(t('language')),
                                trailing: DropdownButton<String>(
                                  key: const Key('app_language'),
                                  value: s.lang,
                                  items: [
                                    for (final item in appLanguages.entries)
                                      DropdownMenuItem(
                                        value: item.key,
                                        child: NooriText(item.value),
                                      ),
                                  ],
                                  onChanged: (v) async {
                                    if (v == null) return;
                                    n.setLang(v);
                                    // Widgets also need localized labels when all alerts are off.
                                    try {
                                      await NoorNotificationService.instance
                                          .syncFromPreferences(prefs);
                                    } catch (error) {
                                      debugPrint(
                                        'Noor reminder sync failed: ${error.runtimeType}',
                                      );
                                    }
                                  },
                                ),
                              ),
                              ListTile(
                                leading: const Icon(Icons.dark_mode),
                                title: NooriText(t('theme')),
                                trailing: DropdownButton<ThemeMode>(
                                  value: s.themeMode,
                                  underline: const SizedBox.shrink(),
                                  items: [
                                    DropdownMenuItem(
                                      value: ThemeMode.system,
                                      child: NooriText(t('theme_system')),
                                    ),
                                    DropdownMenuItem(
                                      value: ThemeMode.light,
                                      child: NooriText(t('theme_light')),
                                    ),
                                    DropdownMenuItem(
                                      value: ThemeMode.dark,
                                      child: NooriText(t('theme_dark')),
                                    ),
                                  ],
                                  onChanged: (v) {
                                    if (v != null) n.setThemeMode(v);
                                  },
                                ),
                              ),
                            ],
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  16,
                                  12,
                                  12,
                                  0,
                                ),
                                child: NooriText(
                                  t('font_size'),
                                  style: TextStyle(
                                    color:
                                        Theme.of(context).brightness ==
                                                Brightness.light
                                            ? Theme.of(
                                              context,
                                            ).colorScheme.primary
                                            : noorGold,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              Slider(
                                value: s.fontScale,
                                min: 0.85,
                                max: 1.4,
                                divisions: 11,
                                onChanged: n.setFontScale,
                              ),
                            ],
                          ),
                          Padding(
                            padding: const EdgeInsets.all(10),
                            child: NoorRatingCard(
                              key: const Key('settings_rate_noor'),
                              bengali: bn,
                            ),
                          ),
                        ],
                        MoreUtility.notifications => [
                          Column(
                            children: [
                              SwitchListTile(
                                key: const Key('prayer_notifications_switch'),
                                title: UiCaption(
                                  s.lang == 'bn'
                                      ? 'পাঁচ ওয়াক্ত নামাজের নোটিফিকেশন'
                                      : s.lang == 'hi'
                                      ? 'पाँचों नमाज़ों की सूचनाएँ'
                                      : s.lang == 'ar'
                                      ? 'إشعارات الصلوات الخمس'
                                      : s.lang == 'ur'
                                      ? 'پانچ نمازوں کی اطلاعات'
                                      : 'Five daily prayer notifications',
                                ),
                                subtitle: NooriText(
                                  uiLabel(
                                    s.lang,
                                    'Uses prayer times for your selected location.',
                                  ),
                                ),
                                value: prayerEnabled,
                                onChanged:
                                    (value) => _setNotification(
                                      'notifications_prayer_enabled',
                                      value,
                                    ),
                              ),
                              const Divider(height: 1),
                              PrayerTools(prefs, bn),
                              SwitchListTile(
                                key: const Key('adhkar_notifications_switch'),
                                title: UiCaption(
                                  s.lang == 'bn'
                                      ? 'সকাল-সন্ধ্যার আমলের রিমাইন্ডার'
                                      : s.lang == 'hi'
                                      ? 'सुबह और शाम के अज़कार'
                                      : s.lang == 'ar'
                                      ? 'أذكار الصباح والمساء'
                                      : s.lang == 'ur'
                                      ? 'صبح و شام کے اذکار'
                                      : 'Morning and evening adhkar reminders',
                                ),
                                subtitle: UiCaption(
                                  s.lang == 'bn'
                                      ? 'প্রতিদিন দুই সময়ে মনে করিয়ে দেবে'
                                      : 'A daily reminder at two selected times',
                                ),
                                value: adhkarEnabled,
                                onChanged:
                                    (value) => _setNotification(
                                      'notifications_adhkar_enabled',
                                      value,
                                    ),
                              ),
                              const Divider(height: 1),
                              SwitchListTile(
                                key: const Key('friday_notifications_switch'),
                                title: UiCaption(
                                  bn
                                      ? 'জুমার দরুদ ও আল-কাহফ'
                                      : s.lang == 'hi'
                                      ? 'जुमे का दुरूद और अल-कहफ़'
                                      : s.lang == 'ar'
                                      ? 'الصلاة على النبي وسورة الكهف يوم الجمعة'
                                      : s.lang == 'ur'
                                      ? 'جمعہ کا درود اور سورۃ الکہف'
                                      : 'Friday salawat and Al-Kahf',
                                ),
                                subtitle: NooriText(
                                  bn
                                      ? 'আল-কাহফ: বৃহস্পতিবার রাত ৮টা ও শুক্রবার সকাল ১০টা ও বিকেল ৩টা।\nদরুদ: বৃহস্পতিবার রাত ৯টা ও শুক্রবার সকাল ১০টা ও বিকেল ৩টা ৩০ মিনিট।\nনির্বাচিত লোকেশনের সময়।'
                                      : 'Al-Kahf: Thursday 8 PM and Friday 10 AM and 3 PM.\nSalawat: Thursday 9 PM and Friday 10 AM and 3:30 PM.\nUses your selected location’s time.',
                                ),
                                value: fridayRemindersEnabled(prefs),
                                onChanged:
                                    (value) => _setNotification(
                                      fridayReminderPreference,
                                      value,
                                    ),
                              ),
                              if (adhkarEnabled) ...[
                                const Divider(height: 1),
                                ListTile(
                                  key: const Key('morning_adhkar_time'),
                                  leading: const Icon(Icons.wb_sunny_outlined),
                                  title: NooriText(
                                    s.lang == 'bn'
                                        ? 'সকালের সময়'
                                        : 'Morning time',
                                  ),
                                  trailing: NooriText(
                                    _timeLabel(_morningHour, _morningMinute),
                                  ),
                                  onTap:
                                      () => _chooseReminderTime(morning: true),
                                ),
                                ListTile(
                                  key: const Key('evening_adhkar_time'),
                                  leading: const Icon(
                                    Icons.nights_stay_outlined,
                                  ),
                                  title: NooriText(
                                    s.lang == 'bn'
                                        ? 'সন্ধ্যার সময়'
                                        : 'Evening time',
                                  ),
                                  trailing: NooriText(
                                    _timeLabel(_eveningHour, _eveningMinute),
                                  ),
                                  onTap:
                                      () => _chooseReminderTime(morning: false),
                                ),
                              ],
                            ],
                          ),
                        ],
                        MoreUtility.help => [
                          ListTile(
                            leading: const Icon(Icons.menu_book),
                            title: UiCaption(
                              bn
                                  ? 'কুরআন ও তিলাওয়াতের তথ্যসূত্র'
                                  : s.lang == 'hi'
                                  ? 'क़ुरआन और तिलावत के स्रोत'
                                  : s.lang == 'ar'
                                  ? 'مصادر القرآن والتلاوة'
                                  : s.lang == 'ur'
                                  ? 'قرآن اور تلاوت کے ماخذ'
                                  : 'Quran and recitation sources',
                            ),
                            onTap:
                                () => Navigator.push(
                                  context,
                                  MaterialPageRoute<void>(
                                    builder: (_) => const QuranSources(),
                                  ),
                                ),
                          ),
                          ListTile(
                            leading: const Icon(Icons.flag_outlined),
                            title: UiCaption(
                              bn
                                  ? 'কুরআন, হাদিস বা দোয়ার ভুল জানান'
                                  : 'Report Quran, Hadith or Dua text',
                            ),
                            subtitle: UiCaption(
                              bn
                                  ? 'বিষয় ও নম্বর লিখে শেয়ার করুন'
                                  : 'Share the item and reference for review',
                            ),
                            onTap: () => _reportContentError(bn),
                          ),
                          Column(
                            children: [
                              ListTile(
                                leading: const Icon(Icons.support_agent),
                                title: UiCaption(
                                  s.lang == 'bn'
                                      ? 'যোগাযোগ করুন'
                                      : 'Contact Us',
                                ),
                                onTap: _contact,
                              ),
                              ListTile(
                                key: const Key('more_privacy_policy'),
                                leading: const Icon(Icons.privacy_tip_outlined),
                                title: UiCaption(
                                  s.lang == 'bn'
                                      ? 'প্রাইভেসি পলিসি'
                                      : 'Privacy Policy',
                                ),
                                onTap: _openPrivacyPolicy,
                              ),
                              ListTile(
                                key: const Key('more_account_deletion'),
                                leading: const Icon(Icons.delete_outline),
                                title: UiCaption(
                                  s.lang == 'bn'
                                      ? 'অ্যাকাউন্ট মুছে ফেলা'
                                      : 'Delete Account',
                                ),
                                onTap: _openAccountDeletionPage,
                              ),
                            ],
                          ),
                        ],
                        MoreUtility.donate => [_donationMethods(context, s.lang)],
                      },
                    ),
                  );
                },
              ),
        ),
      );
    } finally {
      _utilityOpen = false;
    }
  }

  Widget _donationMethods(BuildContext context, String lang) {
    final bn = lang == 'bn';
    final purpose = switch (lang) {
      'bn' => 'আপনার অনুদানের অর্থ নূরী অ্যাপের ভবিষ্যৎ উন্নয়ন ও মানুষের কল্যাণে ব্যয় করা হবে।',
      'hi' => 'आपके दान का उपयोग नूरी ऐप के आगे के विकास और जनकल्याण के लिए किया जाएगा।',
      'ur' => 'آپ کا عطیہ نوری ایپ کی مزید ترقی اور لوگوں کی فلاح و بہبود کے لیے استعمال کیا جائے گا۔',
      'ar' => 'سيُستخدم تبرعك في تطوير تطبيق نوري مستقبلاً وفي أعمال تنفع الناس.',
      'id' => 'Donasi Anda akan digunakan untuk pengembangan aplikasi Noori ke depan dan untuk kesejahteraan masyarakat.',
      'ms' => 'Sumbangan anda akan digunakan untuk pembangunan aplikasi Noori pada masa hadapan dan untuk kebajikan masyarakat.',
      'tr' => 'Bağışınız, Noori uygulamasının geliştirilmesi ve toplum yararına çalışmalar için kullanılacaktır.',
      'fr' => 'Votre don servira à poursuivre le développement de l’application Noori et à financer des actions de solidarité.',
      _ => 'Your donation will support the future development of the Noori app and help people in the community.',
    };
    const accounts = {
      'bKash': '01750888880',
      'Nagad': '01750888880',
      'Rocket': '017508888803',
    };
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: NooriText(
            purpose,
            key: const Key('donation_purpose'),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(height: 1.55),
          ),
        ),
        for (final account in accounts.entries)
          ListTile(
            leading: const Icon(
              Icons.account_balance_wallet_outlined,
              color: noorGold,
            ),
            title: NooriText(account.key),
            subtitle: SelectableText(account.value),
            trailing: IconButton(
              tooltip: bn ? 'নম্বর কপি করুন' : 'Copy number',
              icon: const Icon(Icons.copy_rounded),
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: account.value));
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: NooriText(
                        bn ? 'নম্বর কপি হয়েছে' : 'Number copied',
                      ),
                    ),
                  );
                }
              },
            ),
          ),
        Padding(
          padding: const EdgeInsets.all(12),
          child: UiCaption(
            bn
                ? 'পেমেন্টের আগে নম্বর যাচাই করুন।'
                : 'Verify the number before payment.',
            style: TextStyle(
              color:
                  Theme.of(context).brightness == Brightness.light
                      ? Theme.of(context).colorScheme.primary
                      : noorGold,
            ),
          ),
        ),
      ],
    );
  }

  ThemeData _moreTheme(BuildContext context) {
    final inherited = Theme.of(context);
    if (inherited.brightness == Brightness.light) return inherited;
    final inheritedText = inherited.textTheme.bodyMedium;
    return ThemeData.dark().copyWith(
      textTheme: ThemeData.dark().textTheme.apply(
        fontFamily: inheritedText?.fontFamily,
        fontFamilyFallback: inheritedText?.fontFamilyFallback,
      ),
      colorScheme: ThemeData.dark().colorScheme.copyWith(
        primary: noorGold,
        onPrimary: noorEmerald,
        surface: const Color(0xFF103F31),
        onSurface: noorIvory,
        onSurfaceVariant: noorIvory,
      ),
      cardTheme: const CardThemeData(color: Color(0xFF103F31), elevation: 0),
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<int>(moreNotificationJumpProvider, (previous, next) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _openUtility(MoreUtility.notifications);
      });
    });
    if (!widget.active) return const SizedBox.shrink();
    final prefs = ref.read(sharedPrefsProvider);
    final s = ref.watch(settingsProvider);
    final bn = s.lang == 'bn';
    final theme = _moreTheme(context);
    return Scaffold(
      key: const Key('more_scaffold'),
      backgroundColor:
          theme.brightness == Brightness.light
              ? theme.scaffoldBackgroundColor
              : noorEmerald,
      appBar: noorAppBar(onSettings: () => _openUtility(MoreUtility.settings)),
      body: Theme(
        data: theme,
        child: ListView(
          key: const Key('more_scroll'),

          padding: const EdgeInsets.fromLTRB(12, 11, 12, 24),
          children: [
            AmalCard(prefs: prefs, bn: bn),
            const SizedBox(height: 9),
            _accountEntry(s.lang),
            const SizedBox(height: 9),
            _personalProfileEntry(s.lang, prefs),
            const SizedBox(height: 9),
            _progressDashboard(s),
            const SizedBox(height: 9),
            _ramadanEntry(s, prefs),
            const SizedBox(height: 10),
            _toolRow(
              title: localLesson(libraryTitle, s.lang),
              icon: Icons.auto_stories_outlined,
              onTap: () => openN(context, const LearningLibrary()),
            ),
            _toolRow(
              title: readingLabel(context, 0),
              icon: Icons.search,
              onTap: () => openN(context, const LibrarySearch()),
            ),
            _toolRow(
              title: readingLabel(context, 1),
              icon: Icons.calendar_month_outlined,
              onTap: () => openN(context, ReadingMonth(prefs)),
            ),
            _toolRow(
              title: collectionTitle(context),
              icon: Icons.folder_copy_outlined,
              onTap: () => openN(context, const Collections()),
            ),
            _toolRow(
              title: layoutTitle(context),
              icon: Icons.dashboard_customize_outlined,
              onTap: () => openN(context, const HomePreferences()),
            ),
            _toolRow(
              title: duaTitle(context),
              icon: Icons.volunteer_activism_outlined,
              onTap: () => openN(context, const PersonalDuas()),
            ),
            _toolRow(
              title: calendarTitle(context),
              icon: Icons.calendar_month_outlined,
              onTap: () => openN(context, const IslamicDays()),
            ),

            const SizedBox(height: 7),
            _toolRow(
              title:
                  bn
                      ? 'সব ফিচার'
                      : s.lang == 'hi'
                      ? 'सभी सुविधाएँ'
                      : s.lang == 'ar'
                      ? 'جميع المزايا'
                      : s.lang == 'ur'
                      ? 'تمام خصوصیات'
                      : 'All Features',
              icon: Icons.apps_rounded,
              onTap:
                  () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const FeaturesScreen(),
                    ),
                  ),
            ),
            const SizedBox(height: 15),
            MoreUtilityDashboard(
              key: const Key('more_utility_dashboard'),
              bengali: bn,
              onOpen: _openUtility,
            ),
          ],
        ),
      ),
    );
  }
}
