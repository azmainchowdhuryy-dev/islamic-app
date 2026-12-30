import 'package:flutter/services.dart' show MissingPluginException;
import '../../core/services/content_links.dart';
import 'library_search.dart';
import '../../core/services/app_health.dart';
import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:islamic_app/shared/widgets/noori_text.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/localization/app_strings.dart';
import '../../core/navigation/navigation_provider.dart';
import '../../core/services/noor_notification_service.dart';
import '../../core/services/prefs.dart';
import 'noor_navigation_bar.dart';
import '../../features/hadith/screens/hadith_dua_screen.dart';
import '../../features/home/screens/home_screen.dart';
import '../../features/settings/screens/more_screen.dart';
import '../../features/quran/screens/short_surahs_screen.dart';
import '../../features/tasbih/screens/tasbih_screen.dart';

class MainShell extends ConsumerStatefulWidget {
  const MainShell({super.key});

  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell>
    with WidgetsBindingObserver {
  final _visited = <int>{0};
  Timer? _prayerPromptTimer;
  Timer? _adhkarPromptTimer;
  bool _promptVisible = false;

  static const _acceptedKey = 'prayer_notification_prompt_accepted';
  static const _nextPromptKey = 'prayer_notification_prompt_next_at';
  static const _initialDelay = Duration(minutes: 2);
  static const _repeatDelay = Duration(days: 7);
  static const _adhkarAcceptedKey = 'adhkar_notification_prompt_accepted';
  static const _adhkarNextPromptKey = 'adhkar_notification_prompt_next_at';
  static const _firstOpenKey = 'noor_first_open_at';
  static const _adhkarInitialDelay = Duration(days: 1);
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        if (nooriHost.isNotEmpty) {
          unawaited(
            linkBridge.invokeMethod<void>('campaign').catchError((Object _) {}),
          );
          linkBridge.setMethodCallHandler((call) async {
            if (call.method == 'pending') unawaited(_readShared());
          });
          unawaited(_readShared());
        }
        unawaited(_refreshReminders());
        _schedulePrayerNotificationPrompt();
        _scheduleAdhkarNotificationPrompt();
      }
    });
  }

  Future<void> _readShared() async {
    try {
      final raw = await linkBridge.invokeMethod<String>('take');
      if (raw == null || !mounted) return;
      final path = readLink(raw);
      if (path != null) await openContent(context, path);
    } on MissingPluginException {
      return;
    } catch (_) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              Localizations.localeOf(context).languageCode == 'bn'
                  ? 'লিংকটি খোলা যায়নি'
                  : 'Content unavailable',
            ),
          ),
        );
    }
  }

  Duration _lastZone = DateTime.now().timeZoneOffset;
  Future<void> _refreshReminders() async {
    final service = NoorNotificationService.instance;
    try {
      await service.initialize();
      if (!mounted) return;
      service.consumePendingNotificationNavigation();
      await service.syncFromPreferences(ref.read(sharedPrefsProvider));
    } catch (e) {
      AppHealth.record('schedule');
      debugPrint('Reminder refresh failed: ${e.runtimeType}');
    }
  }

  @override
  void dispose() {
    if (nooriHost.isNotEmpty) linkBridge.setMethodCallHandler(null);
    WidgetsBinding.instance.removeObserver(this);
    _prayerPromptTimer?.cancel();
    _adhkarPromptTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      final offset = DateTime.now().timeZoneOffset;
      if (offset != _lastZone) {
        _lastZone = offset;
        unawaited(_refreshReminders());
      }
      _schedulePrayerNotificationPrompt();
      _scheduleAdhkarNotificationPrompt();
    } else {
      _prayerPromptTimer?.cancel();
      _adhkarPromptTimer?.cancel();
    }
  }

  void _schedulePrayerNotificationPrompt() {
    _prayerPromptTimer?.cancel();
    _prayerPromptTimer = null;
    if (!mounted || _promptVisible) return;

    final prefs = ref.read(sharedPrefsProvider);
    if (prefs.getBool(_acceptedKey) == true ||
        prefs.getBool('notifications_prayer_enabled') == true) {
      return;
    }

    final savedDue = prefs.getInt(_nextPromptKey);
    final now = DateTime.now();
    final firstOpenMs = prefs.getInt(_firstOpenKey);
    final firstOpen =
        firstOpenMs == null
            ? now
            : DateTime.fromMillisecondsSinceEpoch(firstOpenMs);
    if (firstOpenMs == null) {
      unawaited(prefs.setInt(_firstOpenKey, now.millisecondsSinceEpoch));
    }
    final due =
        savedDue == null
            ? firstOpen.add(_initialDelay)
            : DateTime.fromMillisecondsSinceEpoch(savedDue);
    final delay = due.difference(now);

    if (delay <= Duration.zero) {
      _prayerPromptTimer = Timer(const Duration(milliseconds: 300), () {
        if (mounted) _showPrayerNotificationPrompt();
      });
    } else {
      _prayerPromptTimer = Timer(delay, () {
        if (mounted) _showPrayerNotificationPrompt();
      });
    }
  }

  Future<void> _showPrayerNotificationPrompt() async {
    if (!mounted || _promptVisible) return;
    final prefs = ref.read(sharedPrefsProvider);
    if (prefs.getBool(_acceptedKey) == true ||
        prefs.getBool('notifications_prayer_enabled') == true) {
      return;
    }

    // Do not cover the Friday reading reminder (or another open route).
    if (ModalRoute.of(context)?.isCurrent == false) {
      _prayerPromptTimer?.cancel();
      _prayerPromptTimer = Timer(const Duration(seconds: 3), () {
        if (mounted) unawaited(_showPrayerNotificationPrompt());
      });
      return;
    }

    _promptVisible = true;
    final lang = ref.read(stringsProvider).lang;
    final agreed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder:
          (dialogContext) => AlertDialog(
            icon: const Icon(Icons.notifications_active_outlined, size: 34),
            title: NooriText(
              lang == 'bn'
                  ? 'নামাজের সময় নোটিফিকেশন চালু করবেন?'
                  : 'Turn on prayer time notifications?',
            ),
            content: NooriText(
              lang == 'bn'
                  ? 'নির্বাচিত এলাকার ওয়াক্ত অনুযায়ী নূরী মনে করিয়ে দেবে। Android-এর ব্যাটারি সেটিংসের কারণে নোটিফিকেশন দেরিতে আসতে পারে।'
                  : 'Noori schedules reminders for the prayer times in your selected location. Android battery settings may delay delivery.',
            ),
            actions: [
              TextButton(
                key: const Key('prayer_notification_prompt_later'),
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: NooriText(lang == 'bn' ? 'এখন নয়' : 'Not now'),
              ),
              FilledButton(
                key: const Key('prayer_notification_prompt_agree'),
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: NooriText(lang == 'bn' ? 'চালু করুন' : 'Turn on'),
              ),
            ],
          ),
    );

    if (!mounted) return;
    _promptVisible = false;
    _scheduleAdhkarNotificationPrompt();

    if (agreed == true) {
      final granted =
          await NoorNotificationService.instance.requestPermission();
      if (!mounted) return;
      if (granted) {
        await prefs.setBool('notifications_prayer_enabled', true);
        await prefs.setBool(_acceptedKey, true);
        if (mounted) {
          ref.read(notificationSettingsRevisionProvider.notifier).state++;
        }
        await prefs.remove(_nextPromptKey);
        await NoorNotificationService.instance.syncFromPreferences(prefs);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: NooriText(
              lang == 'bn'
                  ? 'নামাজের সময়ের নোটিফিকেশন চালু হয়েছে।'
                  : 'Prayer time notifications are enabled.',
            ),
          ),
        );
      } else {
        await _scheduleNextPrompt(prefs);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: NooriText(
              lang == 'bn'
                  ? 'নোটিফিকেশন অনুমতি পাওয়া যায়নি। ৭ দিন পর আবার জিজ্ঞেস করা হবে।'
                  : 'Notification permission was not granted. We will ask again in 7 days.',
            ),
          ),
        );
      }
    } else {
      await _scheduleNextPrompt(prefs);
    }
  }

  void _scheduleAdhkarNotificationPrompt() {
    if (!mounted || _promptVisible) return;
    final prefs = ref.read(sharedPrefsProvider);
    if (prefs.getBool(_adhkarAcceptedKey) == true ||
        prefs.getBool('notifications_adhkar_enabled') == true)
      return;
    final now = DateTime.now();
    final firstOpenMs = prefs.getInt(_firstOpenKey);
    final firstOpen =
        firstOpenMs == null
            ? now
            : DateTime.fromMillisecondsSinceEpoch(firstOpenMs);
    if (firstOpenMs == null) {
      unawaited(prefs.setInt(_firstOpenKey, now.millisecondsSinceEpoch));
    }
    final savedDue = prefs.getInt(_adhkarNextPromptKey);
    final due =
        savedDue == null
            ? firstOpen.add(_adhkarInitialDelay)
            : DateTime.fromMillisecondsSinceEpoch(savedDue);
    final delay = due.difference(now);
    _adhkarPromptTimer?.cancel();
    _adhkarPromptTimer = Timer(delay.isNegative ? Duration.zero : delay, () {
      if (mounted) _showAdhkarNotificationPrompt();
    });
  }

  Future<void> _showAdhkarNotificationPrompt() async {
    if (!mounted || _promptVisible) return;
    final prefs = ref.read(sharedPrefsProvider);
    if (prefs.getBool(_adhkarAcceptedKey) == true ||
        prefs.getBool('notifications_adhkar_enabled') == true)
      return;
    _promptVisible = true;
    final lang = ref.read(stringsProvider).lang;
    final agreed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder:
          (dialogContext) => AlertDialog(
            icon: const Icon(Icons.wb_twilight_rounded, size: 34),
            title: NooriText(
              lang == 'bn'
                  ? 'সকাল-সন্ধ্যার আমলের রিমাইন্ডার চালু করবেন?'
                  : 'Turn on morning and evening adhkar reminders?',
            ),
            content: NooriText(
              lang == 'bn'
                  ? 'প্রতিদিন সকালে ও সন্ধ্যায় মাসনুন যিকির ও দোয়া পড়ার কথা নূরী আপনাকে মনে করিয়ে দেবে।'
                  : 'Noori can remind you to read the morning and evening adhkar every day.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: NooriText(lang == 'bn' ? 'এখন নয়' : 'Not now'),
              ),
              FilledButton(
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: NooriText(lang == 'bn' ? 'চালু করুন' : 'Turn on'),
              ),
            ],
          ),
    );
    if (!mounted) return;
    _promptVisible = false;
    _schedulePrayerNotificationPrompt();
    if (agreed == true) {
      final granted =
          await NoorNotificationService.instance.requestPermission();
      if (!mounted) return;
      if (granted) {
        await prefs.setBool('notifications_adhkar_enabled', true);
        await prefs.setBool(_adhkarAcceptedKey, true);
        await prefs.remove(_adhkarNextPromptKey);
        if (mounted) {
          ref.read(notificationSettingsRevisionProvider.notifier).state++;
        }
        await NoorNotificationService.instance.syncFromPreferences(prefs);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: NooriText(
              lang == 'bn'
                  ? 'সকাল-সন্ধ্যার আমলের রিমাইন্ডার চালু হয়েছে।'
                  : 'Morning and evening reminders are enabled.',
            ),
          ),
        );
      } else {
        await _scheduleAdhkarPromptAgain(prefs);
      }
    } else {
      await _scheduleAdhkarPromptAgain(prefs);
    }
  }

  Future<void> _scheduleAdhkarPromptAgain(SharedPreferences prefs) async {
    final next = DateTime.now().add(_repeatDelay);
    await prefs.setInt(_adhkarNextPromptKey, next.millisecondsSinceEpoch);
    _adhkarPromptTimer?.cancel();
    _adhkarPromptTimer = Timer(_repeatDelay, () {
      if (mounted) _showAdhkarNotificationPrompt();
    });
    _schedulePrayerNotificationPrompt();
  }

  Future<void> _scheduleNextPrompt(SharedPreferences prefs) async {
    final next = DateTime.now().add(_repeatDelay);
    await prefs.setInt(_nextPromptKey, next.millisecondsSinceEpoch);
    _schedulePrayerNotificationPromptAt(next);
  }

  void _schedulePrayerNotificationPromptAt(DateTime due) {
    _prayerPromptTimer?.cancel();
    final delay = due.difference(DateTime.now());
    _prayerPromptTimer = Timer(delay.isNegative ? Duration.zero : delay, () {
      if (mounted) _showPrayerNotificationPrompt();
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = ref.watch(stringsProvider).t;
    final index = ref.watch(mainNavigationIndexProvider);
    _visited.add(index);
    const destinationOrder = [0, 2, 1, 3, 4];
    final screen = Scaffold(
      body: IndexedStack(
        index: index,
        children: [
          const HomeScreen(),
          if (_visited.contains(1))
            HadithDuaScreen(backActive: index == 1, onRootBack: _returnHome)
          else
            const SizedBox.shrink(),
          if (_visited.contains(2))
            ShortSurahsScreen(backActive: index == 2, onRootBack: _returnHome)
          else
            const SizedBox.shrink(),
          if (_visited.contains(3))
            const TasbihScreen()
          else
            const SizedBox.shrink(),
          // Listen for the Home notification shortcut from the first frame.
          MoreScreen(active: index == 4),
        ],
      ),
      bottomNavigationBar: NoorNavigationBar(
        key: const Key('noor-five-tab-bar'),
        selectedIndex: destinationOrder.indexOf(index),
        labels: [
          t('home'),
          t('nav_quran'),
          t('hadith_dua'),
          t('tasbih'),
          t('more'),
        ],
        onSelected:
            (i) =>
                ref.read(mainNavigationIndexProvider.notifier).state =
                    destinationOrder[i],
      ),
    );
    // Quran and Hadith/Dua handle Back for their own subviews first.
    // The two flat tabs only need the root-to-Home fallback.
    final flatTabActive = index == 3 || index == 4;
    return PopScope<Object?>(
      canPop: !flatTabActive,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && flatTabActive) _returnHome();
      },
      child: screen,
    );
  }

  void _returnHome() {
    ref.read(mainNavigationIndexProvider.notifier).state = 0;
  }
}
