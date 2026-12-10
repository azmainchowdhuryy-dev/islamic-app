import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/localization/app_strings.dart';
import '../../core/navigation/navigation_provider.dart';
import '../../core/services/noor_notification_service.dart';
import '../../core/services/prefs.dart';
import '../../core/services/noor_auth_service.dart';
import '../../features/auth/screens/account_screen.dart';
import 'noor_navigation_bar.dart';
import '../../features/hadith/screens/hadith_dua_screen.dart';
import '../../features/home/screens/home_screen.dart';
import '../../features/settings/screens/more_screen.dart';
import '../../features/quran/screens/short_surahs_screen.dart';
import '../../features/tasbih/screens/tasbih_screen.dart';

/// Authentication signals used by the Google backup reminder.
final googleBackupAuthProvider =
    Provider<({bool Function() isSignedIn, Stream<bool> changes})>((ref) {
      final auth = NoorAuthService.instance;
      return (
        isSignedIn: () => auth.isSignedIn,
        changes: auth.authStateChanges.map((user) => user != null),
      );
    });

class MainShell extends ConsumerStatefulWidget {
  const MainShell({super.key});

  @override
  ConsumerState<MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<MainShell>
    with WidgetsBindingObserver {
  Timer? _prayerPromptTimer;
  Timer? _adhkarPromptTimer;
  Timer? _googleBackupPromptTimer;
  StreamSubscription<bool>? _authSubscription;
  DialogRoute<bool>? _googleBackupDialog;
  bool _googleBackupSatisfied = false;
  bool _promptVisible = false;

  static const _acceptedKey = 'prayer_notification_prompt_accepted';
  static const _nextPromptKey = 'prayer_notification_prompt_next_at';
  static const _initialDelay = Duration(minutes: 2);
  static const _repeatDelay = Duration(days: 7);
  static const _adhkarAcceptedKey = 'adhkar_notification_prompt_accepted';
  static const _adhkarNextPromptKey = 'adhkar_notification_prompt_next_at';
  static const _firstOpenKey = 'noor_first_open_at';
  static const _adhkarInitialDelay = Duration(days: 1);
  static const _googleBackupCompletedKey =
      'noor_google_backup_prompt_completed';
  static const _googleBackupFirstOpenKey =
      'noor_google_backup_prompt_first_open_at';
  static const _googleBackupNextKey = 'noor_google_backup_prompt_next_at';
  static const _googleBackupIgnoredCountKey =
      'noor_google_backup_prompt_ignored_count';
  static const _googleBackupInitialDelay = Duration(minutes: 10);
  static const _googleBackupFirstRepeatDelay = Duration(days: 3);
  static const _googleBackupRepeatDelay = Duration(days: 7);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        NoorNotificationService.instance.consumePendingNotificationNavigation();
        _schedulePrayerNotificationPrompt();
        _scheduleAdhkarNotificationPrompt();
        final auth = ref.read(googleBackupAuthProvider);
        _authSubscription = auth.changes.listen((signedIn) {
          if (!mounted) return;
          if (signedIn) {
            _completeGoogleBackupPrompt();
          } else {
            _scheduleGoogleBackupPrompt();
          }
        });
        if (auth.isSignedIn()) {
          _completeGoogleBackupPrompt();
        } else {
          _scheduleGoogleBackupPrompt();
        }
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _prayerPromptTimer?.cancel();
    _adhkarPromptTimer?.cancel();
    _googleBackupPromptTimer?.cancel();
    _authSubscription?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _schedulePrayerNotificationPrompt();
      _scheduleAdhkarNotificationPrompt();
      _scheduleGoogleBackupPrompt();
    } else {
      _prayerPromptTimer?.cancel();
      _adhkarPromptTimer?.cancel();
      _googleBackupPromptTimer?.cancel();
    }
  }

  bool get _hasGoogleBackupAccount =>
      _googleBackupSatisfied || ref.read(googleBackupAuthProvider).isSignedIn();

  void _completeGoogleBackupPrompt() {
    if (_googleBackupSatisfied) return;
    _googleBackupSatisfied = true;
    _googleBackupPromptTimer?.cancel();
    _googleBackupPromptTimer = null;

    // Remove only this dialog, never an account page or an unrelated dialog.
    final route = _googleBackupDialog;
    if (route != null && route.isActive) {
      route.navigator?.removeRoute(route);
    }

    final prefs = ref.read(sharedPrefsProvider);
    unawaited(_saveGoogleBackupCompletion(prefs));
  }

  Future<void> _saveGoogleBackupCompletion(SharedPreferences prefs) async {
    await prefs.setBool(_googleBackupCompletedKey, true);
    await prefs.remove(_googleBackupNextKey);
  }

  void _scheduleGoogleBackupPrompt() {
    _googleBackupPromptTimer?.cancel();
    _googleBackupPromptTimer = null;
    if (!mounted || _promptVisible || _hasGoogleBackupAccount) {
      return;
    }

    final prefs = ref.read(sharedPrefsProvider);
    if (prefs.getBool(_googleBackupCompletedKey) == true) return;

    final now = DateTime.now();
    var firstOpenMs = prefs.getInt(_googleBackupFirstOpenKey);
    if (firstOpenMs == null) {
      firstOpenMs = now.millisecondsSinceEpoch;
      unawaited(prefs.setInt(_googleBackupFirstOpenKey, firstOpenMs));
    }
    final nextPromptMs = prefs.getInt(_googleBackupNextKey);
    final due =
        nextPromptMs == null
            ? DateTime.fromMillisecondsSinceEpoch(
              firstOpenMs,
            ).add(_googleBackupInitialDelay)
            : DateTime.fromMillisecondsSinceEpoch(nextPromptMs);
    final delay = due.difference(now);
    _googleBackupPromptTimer = Timer(
      delay.isNegative ? Duration.zero : delay,
      () {
        if (mounted) _showGoogleBackupPrompt();
      },
    );
  }

  Future<void> _showGoogleBackupPrompt() async {
    if (!mounted || _promptVisible || _hasGoogleBackupAccount) {
      return;
    }
    final prefs = ref.read(sharedPrefsProvider);
    if (prefs.getBool(_googleBackupCompletedKey) == true) return;

    _promptVisible = true;
    final lang = ref.read(stringsProvider).lang;
    final route = DialogRoute<bool>(
      context: context,
      barrierDismissible: false,
      builder:
          (dialogContext) => AlertDialog(
            icon: const Icon(Icons.cloud_sync_rounded, size: 38),
            title: Text(
              lang == 'bn'
                  ? 'আপনার Noor ডেটা নিরাপদে রাখুন'
                  : 'Keep your Noor data safe',
            ),
            content: Text(
              lang == 'bn'
                  ? 'Google দিয়ে লগইন করলে আপনার অ্যাকাউন্ট তৈরি হবে। ভবিষ্যতে বুকমার্ক, তাসবিহ ও ব্যক্তিগত অগ্রগতি ব্যাকআপ ও Restore করার সুবিধা যোগ করা যাবে।'
                  : 'Sign in with Google to create your Noor account. This prepares your account for future backup and restore of bookmarks, Tasbih and personal progress.',
            ),
            actions: [
              TextButton(
                key: const Key('google_backup_prompt_ignore'),
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: Text(lang == 'bn' ? 'Ignore' : 'Ignore'),
              ),
              FilledButton.icon(
                key: const Key('google_backup_prompt_login'),
                onPressed: () => Navigator.of(dialogContext).pop(true),
                icon: const Icon(Icons.login_rounded),
                label: Text(
                  lang == 'bn' ? 'Google দিয়ে লগইন' : 'Login with Google',
                ),
              ),
            ],
          ),
    );

    _googleBackupDialog = route;
    try {
      final openLogin = await Navigator.of(
        context,
        rootNavigator: true,
      ).push<bool>(route);
      _googleBackupDialog = null;
      if (!mounted) return;
      if (_hasGoogleBackupAccount) {
        _completeGoogleBackupPrompt();
        return;
      }

      // Keep the prompt flow locked while the user chooses a Google account.
      if (openLogin == true) {
        await Navigator.of(
          context,
        ).push(MaterialPageRoute<void>(builder: (_) => const AccountScreen()));
        if (!mounted) return;
        if (_hasGoogleBackupAccount) {
          _completeGoogleBackupPrompt();
          return;
        }
      }
      await _scheduleGoogleBackupReminder(prefs);
    } finally {
      _googleBackupDialog = null;
      _promptVisible = false;
      if (mounted) {
        _schedulePrayerNotificationPrompt();
        _scheduleAdhkarNotificationPrompt();
      }
    }
  }

  Future<void> _scheduleGoogleBackupReminder(SharedPreferences prefs) async {
    if (!mounted || _hasGoogleBackupAccount) return;
    final ignored = prefs.getInt(_googleBackupIgnoredCountKey) ?? 0;
    final delay =
        ignored == 0 ? _googleBackupFirstRepeatDelay : _googleBackupRepeatDelay;
    await prefs.setInt(_googleBackupIgnoredCountKey, ignored + 1);
    if (!mounted || _hasGoogleBackupAccount) return;
    final next = DateTime.now().add(delay);
    await prefs.setInt(_googleBackupNextKey, next.millisecondsSinceEpoch);
    if (!mounted) return;
    if (_hasGoogleBackupAccount) {
      await prefs.remove(_googleBackupNextKey);
      return;
    }
    _googleBackupPromptTimer?.cancel();
    _googleBackupPromptTimer = Timer(delay, () {
      if (mounted) _showGoogleBackupPrompt();
    });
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
            title: Text(
              lang == 'bn'
                  ? 'নামাজের সময় নোটিফিকেশন চালু করবেন?'
                  : 'Turn on prayer time notifications?',
            ),
            content: Text(
              lang == 'bn'
                  ? 'প্রতিটি ওয়াক্ত শুরু হলে Noor আপনাকে নোটিফিকেশনের মাধ্যমে জানাবে। চাইলে সেটিংস থেকেও পরে এটি পরিবর্তন করতে পারবেন।'
                  : 'Noor can notify you when each of the five daily prayer times begins. You can change this later in Settings.',
            ),
            actions: [
              TextButton(
                key: const Key('prayer_notification_prompt_later'),
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: Text(lang == 'bn' ? 'এখন নয়' : 'Not now'),
              ),
              FilledButton(
                key: const Key('prayer_notification_prompt_agree'),
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: Text(lang == 'bn' ? 'চালু করুন' : 'Turn on'),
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
        ref.read(notificationSettingsRevisionProvider.notifier).state++;
        await prefs.remove(_nextPromptKey);
        await NoorNotificationService.instance.syncFromPreferences(prefs);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              lang == 'bn'
                  ? 'নামাজের সময়ের নোটিফিকেশন চালু হয়েছে।'
                  : 'Prayer time notifications are enabled.',
            ),
          ),
        );
      } else {
        await _scheduleNextPrompt(prefs);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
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
    _scheduleGoogleBackupPrompt();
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
            title: Text(
              lang == 'bn'
                  ? 'সকাল-সন্ধ্যার আমলের রিমাইন্ডার চালু করবেন?'
                  : 'Turn on morning and evening adhkar reminders?',
            ),
            content: Text(
              lang == 'bn'
                  ? 'প্রতিদিন সকালে ও সন্ধ্যায় মাসনুন যিকির ও দোয়া পড়ার কথা Noor আপনাকে মনে করিয়ে দেবে।'
                  : 'Noor can remind you to read the morning and evening adhkar every day.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(dialogContext).pop(false),
                child: Text(lang == 'bn' ? 'এখন নয়' : 'Not now'),
              ),
              FilledButton(
                onPressed: () => Navigator.of(dialogContext).pop(true),
                child: Text(lang == 'bn' ? 'চালু করুন' : 'Turn on'),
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
        ref.read(notificationSettingsRevisionProvider.notifier).state++;
        await NoorNotificationService.instance.syncFromPreferences(prefs);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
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
    _scheduleGoogleBackupPrompt();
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
    const destinationOrder = [0, 2, 1, 3, 4];
    final screen = Scaffold(
      body: IndexedStack(
        index: index,
        children: [
          const HomeScreen(),
          HadithDuaScreen(backActive: index == 1, onRootBack: _returnHome),
          ShortSurahsScreen(backActive: index == 2, onRootBack: _returnHome),
          const TasbihScreen(),
          const MoreScreen(),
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
