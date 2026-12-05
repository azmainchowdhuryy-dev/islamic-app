import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import '../../../core/database/app_database.dart';
import '../../home/models/home_city.dart';
import '../services/quran_activity_tracker.dart';

import '../../../core/localization/app_strings.dart';
import '../../../core/localization/bn_digits.dart';
import '../../../core/services/noor_notification_service.dart';
import '../../../core/services/prefs.dart';
import '../../../core/navigation/navigation_provider.dart';
import '../../../shared/widgets/islamic_logo_widget.dart';
import '../providers/settings_provider.dart';
import 'logo_preview_screen.dart';
import '../../tools/screens/features_screen.dart';
import '../../home/services/prayer_calculator.dart';
import '../../ramadan/screens/ramadan_corner_screen.dart';
import '../../bookmarks/screens/saved_bookmarks_screen.dart';
import '../../auth/screens/account_screen.dart';

class MoreScreen extends ConsumerStatefulWidget {
  const MoreScreen({super.key});

  @override
  ConsumerState<MoreScreen> createState() => _MoreScreenState();
}

class _MoreScreenState extends ConsumerState<MoreScreen> {
  Timer? _activityRefreshTimer;
  late int _morningHour;
  late int _morningMinute;
  late int _eveningHour;
  late int _eveningMinute;

  @override
  void initState() {
    super.initState();
    _activityRefreshTimer = Timer.periodic(const Duration(seconds: 15), (_) {
      if (mounted) setState(() {});
    });
    final prefs = ref.read(sharedPrefsProvider);
    _morningHour = prefs.getInt('adhkar_morning_hour') ?? 6;
    _morningMinute = prefs.getInt('adhkar_morning_minute') ?? 0;
    _eveningHour = prefs.getInt('adhkar_evening_hour') ?? 18;
    _eveningMinute = prefs.getInt('adhkar_evening_minute') ?? 0;
  }

  @override
  void dispose() {
    _activityRefreshTimer?.cancel();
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
              content: Text('নোটিফিকেশন অনুমতি না দিলে রিমাইন্ডার চালু হবে না।'),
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
      helpText: morning ? 'সকালের রিমাইন্ডারের সময়' : 'সন্ধ্যার রিমাইন্ডারের সময়',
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
    if (prefs.getBool('notifications_adhkar_enabled') ?? false) {
      await NoorNotificationService.instance.syncFromPreferences(prefs);
    }
  }

  String _timeLabel(int hour, int minute) {
    final period = hour >= 12 ? 'PM' : 'AM';
    final shownHour = hour % 12 == 0 ? 12 : hour % 12;
    final time = '${shownHour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';
    return '${localizeDigits(time, ref.read(settingsProvider).lang)} $period';
  }


  String _duration(int seconds, bool bn) {
    final h = seconds ~/ 3600, m = (seconds % 3600) ~/ 60;
    return bn ? localizeDigits(h.toString(), 'bn') + ' ঘণ্টা ' + localizeDigits(m.toString(), 'bn') + ' মিনিট' : '$h hr $m min';
  }
  Widget _activityMetric({
    required String label,
    required String value,
    required IconData icon,
    required Color tint,
  }) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest.withOpacity(0.48),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: tint.withOpacity(0.22)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: tint.withOpacity(0.15),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(icon, color: tint, size: 21),
          ),
          const SizedBox(height: 13),
          Text(value, maxLines: 1, overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w800, letterSpacing: -0.4,
            )),
          const SizedBox(height: 4),
          Text(label, maxLines: 2, overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: colors.onSurfaceVariant, height: 1.25,
            )),
        ],
      ),
    );
  }

  Future<void> _location(List<HomeCity> cities) async {
    final prefs = ref.read(sharedPrefsProvider);
    final current = prefs.getString('home_city') ?? 'dhaka';
    final picked = await showDialog<HomeCity>(context: context, builder: (ctx) => AlertDialog(
      title: Text(ref.read(settingsProvider).lang == 'bn' ? 'জেলা নির্বাচন' : 'Choose location'),
      content: SizedBox(height: 420, width: double.maxFinite, child: ListView(children: cities.map((city) => RadioListTile<String>(
        value: city.id, groupValue: current, title: Text(city.name(ref.read(settingsProvider).lang)),
        onChanged: (_) => Navigator.pop(ctx, city),
      )).toList())),
    ));
    if (picked != null) {
      await prefs.setString('home_city', picked.id);
      ref.read(homeCityRevisionProvider.notifier).state++;
      await NoorNotificationService.instance.syncFromPreferences(prefs);
      if (mounted) setState(() {});
    }
  }

  Future<void> _donate() async {
    final bn = ref.read(settingsProvider).lang == 'bn';
    const accounts = {'bKash': '01750888880', 'Nagad': '01750888880', 'Rocket': '017508888803'};
    String? choice;
    await showModalBottomSheet<void>(context: context, showDragHandle: true, builder: (ctx) => StatefulBuilder(builder: (ctx, update) => SafeArea(
      child: Padding(padding: const EdgeInsets.all(20), child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text(bn ? 'অনুদানের মাধ্যম নির্বাচন করুন' : 'Choose donation provider', style: Theme.of(context).textTheme.titleLarge),
        for (final name in accounts.keys) RadioListTile<String>(value: name, groupValue: choice, title: Text(name), onChanged: (v) => update(() => choice = v)),
        if (choice != null) Row(children: [
          Expanded(child: SelectableText(accounts[choice]!, style: Theme.of(context).textTheme.titleLarge)),
          IconButton(icon: const Icon(Icons.copy), onPressed: () async {
            await Clipboard.setData(ClipboardData(text: accounts[choice]!));
            if (ctx.mounted) Navigator.pop(ctx);
            if (mounted) ScaffoldMessenger.of(this.context).showSnackBar(SnackBar(content: Text(bn ? 'নম্বর কপি হয়েছে' : 'Number copied')));
          }),
        ]),
        if (choice != null) Text(bn ? 'পেমেন্টের আগে নম্বর যাচাই করুন।' : 'Verify the number before payment.'),
      ])),
    )));
  }

  Future<void> _contact() async {
    final bn = ref.read(settingsProvider).lang == 'bn';
    await showModalBottomSheet<void>(context: context, showDragHandle: true, builder: (ctx) => SafeArea(child: Column(mainAxisSize: MainAxisSize.min, children: [
      ListTile(title: Text(bn ? 'যোগাযোগ করুন' : 'Contact Us'), subtitle: Text(bn ? 'সমস্যা ও মতামত জানান' : 'Problems and feedback')),
      ListTile(leading: const Icon(Icons.email), title: const Text('azmain93@gmail.com'), trailing: const Icon(Icons.copy), onTap: () async { await Clipboard.setData(const ClipboardData(text: 'azmain93@gmail.com')); if (ctx.mounted) Navigator.pop(ctx); }),
      ListTile(leading: const Icon(Icons.phone), title: const Text('+8801750888880'), trailing: const Icon(Icons.copy), onTap: () async { await Clipboard.setData(const ClipboardData(text: '+8801750888880')); if (ctx.mounted) Navigator.pop(ctx); }),
    ])));
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(notificationSettingsRevisionProvider);
    final prefs = ref.read(sharedPrefsProvider);
    final prayerEnabled = prefs.getBool('notifications_prayer_enabled') ?? false;
    final adhkarEnabled = prefs.getBool('notifications_adhkar_enabled') ?? false;
    final t = ref.watch(stringsProvider).t;
    final s = ref.watch(settingsProvider);
    final n = ref.read(settingsProvider.notifier);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(t('more'))),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Container(
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF0B3B36), Color(0xFF17665A), Color(0xFF19816E)],
            ),
            borderRadius: BorderRadius.circular(26),
            boxShadow: [BoxShadow(color: const Color(0xFF0B3B36).withOpacity(0.22),
              blurRadius: 18, offset: const Offset(0, 8))],
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              key: const Key('more_logo_preview'),
              borderRadius: BorderRadius.circular(26),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const LogoPreviewScreen()),
              ),
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(7),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.13),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const IslamicAppLogo(size: 58),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Noor', style: TextStyle(color: Colors.white,
                            fontSize: 24, fontWeight: FontWeight.w800)),
                          const SizedBox(height: 4),
                          Text(s.lang == 'bn'
                            ? 'ইসলামিক শিক্ষা ও ইবাদতের সঙ্গী'
                            : 'Your companion for Islamic learning and worship',
                            style: const TextStyle(color: Colors.white70, fontSize: 12)),
                        ],
                      ),
                    ),
                    const Icon(Icons.arrow_forward_ios_rounded, size: 16, color: Colors.white70),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),
        Card(
          child: ListTile(
            leading: const Icon(Icons.apps_rounded),
            title: Text(s.lang == 'bn' ? 'সব ফিচার' : 'All Features'),
            subtitle: Text(s.lang == 'bn'
                ? 'Noor-এর সব ইবাদত ও ইসলামিক টুল দেখুন'
                : 'Browse all worship and Islamic tools'),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const FeaturesScreen(),
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Consumer(
          builder: (context, ref, _) {
            final cities = ref.watch(homeCitiesProvider);
            final cityId = prefs.getString('home_city') ?? 'dhaka';
            final city = cities.valueOrNull
                ?.where((item) => item.id == cityId)
                .firstOrNull;
            final methodIndex = (prefs.getInt('home_calc_method') ?? 0)
                .clamp(0, PrayerCalculation.values.length - 1)
                .toInt();
            return Card(
              child: ListTile(
                key: const Key('more_ramadan_corner'),
                leading: const CircleAvatar(
                  backgroundColor: Color(0xFFE5F1EC),
                  child: Icon(Icons.nightlight_round, color: Color(0xFF0B6655)),
                ),
                title: Text(s.lang == 'bn' ? 'রমজান কর্নার' : 'Ramadan Corner'),
                subtitle: Text(s.lang == 'bn'
                    ? 'সেহরি, ইফতার ও ৩০ দিনের সময়সূচি'
                    : 'Suhoor, Iftar and the 30-day timetable'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: city == null
                    ? null
                    : () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => RamadanCornerScreen(
                              cityName: city.name(s.lang),
                              latitude: city.lat,
                              longitude: city.lng,
                              calculation: PrayerCalculation.values[methodIndex],
                              hanafi: prefs.getBool('home_hanafi') ?? true,
                              hijriOffset: (prefs.getInt('hijri_offset') ?? 0)
                                  .clamp(-1, 1)
                                  .toInt(),
                              cities: cities.valueOrNull ?? const <HomeCity>[],
                              onCityChanged: (selected) async {
                                await prefs.setString('home_city', selected.id);
                                ref.read(homeCityRevisionProvider.notifier).state++;
                                await NoorNotificationService.instance.syncFromPreferences(prefs);
                                if (mounted) setState(() {});
                              },
                            ),
                          ),
                        ),
              ),
            );
          },
        ),
        const SizedBox(height: 12),
        Text(
          s.lang == 'bn' ? 'নোটিফিকেশন' : 'Notifications',
          style: theme.textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        Card(
          child: Column(
            children: [
              SwitchListTile(
                key: const Key('prayer_notifications_switch'),
                title: Text(s.lang == 'bn'
                    ? 'পাঁচ ওয়াক্ত নামাজের নোটিফিকেশন'
                    : 'Five daily prayer notifications'),
                subtitle: Text(s.lang == 'bn'
                    ? 'প্রতিটি ওয়াক্ত শুরু হলে জানাবে'
                    : 'Alert when each prayer time begins'),
                value: prayerEnabled,
                onChanged: (value) =>
                    _setNotification('notifications_prayer_enabled', value),
              ),
              const Divider(height: 1),
              SwitchListTile(
                key: const Key('adhkar_notifications_switch'),
                title: Text(s.lang == 'bn'
                    ? 'সকাল-সন্ধ্যার আমলের রিমাইন্ডার'
                    : 'Morning and evening adhkar reminders'),
                subtitle: Text(s.lang == 'bn'
                    ? 'প্রতিদিন দুই সময়ে মনে করিয়ে দেবে'
                    : 'A daily reminder at two selected times'),
                value: adhkarEnabled,
                onChanged: (value) =>
                    _setNotification('notifications_adhkar_enabled', value),
              ),
              if (adhkarEnabled) ...[
                const Divider(height: 1),
                ListTile(
                  key: const Key('morning_adhkar_time'),
                  leading: const Icon(Icons.wb_sunny_outlined),
                  title: Text(s.lang == 'bn' ? 'সকালের সময়' : 'Morning time'),
                  trailing: Text(_timeLabel(_morningHour, _morningMinute)),
                  onTap: () => _chooseReminderTime(morning: true),
                ),
                ListTile(
                  key: const Key('evening_adhkar_time'),
                  leading: const Icon(Icons.nights_stay_outlined),
                  title: Text(s.lang == 'bn' ? 'সন্ধ্যার সময়' : 'Evening time'),
                  trailing: Text(_timeLabel(_eveningHour, _eveningMinute)),
                  onTap: () => _chooseReminderTime(morning: false),
                ),
              ],
            ],
          ),
        ),

        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(child: Text(s.lang == 'bn' ? 'আমার ইবাদতের অগ্রগতি' : 'My activity',
              style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800))),
            Icon(Icons.auto_awesome_rounded, color: theme.colorScheme.primary),
          ],
        ),
        const SizedBox(height: 10),
        FutureBuilder<Map<String, int>>(
          future: QuranActivityTracker.instance.summary(),
          builder: (context, snap) {
            final d = snap.data ?? const <String, int>{};
            final bn = s.lang == 'bn';
            final loading = snap.connectionState == ConnectionState.waiting;
            final today = d['todaySeconds'] ?? 0;
            final lifetime = d['lifetimeSeconds'] ?? 0;
            final streak = d['currentStreak'] ?? 0;
            final longest = d['longestStreak'] ?? 0;
            final ayahs = d['ayahCount'] ?? 0;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                GestureDetector(
                  key: const Key('today_quran_reading_card'),
                  behavior: HitTestBehavior.opaque,
                  onTap: () => ref.read(mainNavigationIndexProvider.notifier).state = 2,
                  child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        theme.colorScheme.primary.withOpacity(0.96),
                        theme.colorScheme.tertiary.withOpacity(0.88),
                        const Color(0xFF0B3B36),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(color: theme.colorScheme.primary.withOpacity(0.18),
                        blurRadius: 18, offset: const Offset(0, 8)),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 54, height: 54,
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.16),
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: const Icon(Icons.menu_book_rounded, color: Colors.white, size: 29),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(bn ? 'আজকের কুরআন পাঠ' : 'Today’s Quran reading',
                              style: const TextStyle(color: Colors.white70, fontSize: 13)),
                            const SizedBox(height: 5),
                            Text(loading ? '...' : _duration(today, bn),
                              style: const TextStyle(color: Colors.white, fontSize: 25,
                                fontWeight: FontWeight.w800)),
                            const SizedBox(height: 3),
                            Text(bn ? 'প্রতিদিন অল্প হলেও নিয়মিত পড়ুন' : 'A little every day makes a habit',
                              style: const TextStyle(color: Colors.white70, fontSize: 11)),
                          ],
                        ),
                      ),
                      const Icon(Icons.auto_awesome, color: Color(0xFFFFD98A), size: 25),
                    ],
                  ),
                  ),
                ),
                const SizedBox(height: 12),
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 1.38,
                  children: [
                    _activityMetric(label: bn ? 'মোট কুরআন পাঠের সময়' : 'Total Quran reading time',
                      value: loading ? '...' : _duration(lifetime, bn),
                      icon: Icons.hourglass_bottom_rounded, tint: const Color(0xFF26A69A)),
                    _activityMetric(label: bn ? 'বর্তমান ধারাবাহিকতা' : 'Current streak',
                      value: loading ? '...' : '${localizeDigits(streak, s.lang)} ${bn ? 'দিন' : 'days'}',
                      icon: Icons.local_fire_department_rounded, tint: const Color(0xFFE67E22)),
                    _activityMetric(label: bn ? 'মোট পড়া আয়াত' : 'Verses read',
                      value: loading ? '...' : localizeDigits(ayahs, s.lang),
                      icon: Icons.menu_book_rounded, tint: const Color(0xFF4F8FEA)),
                    _activityMetric(label: bn ? 'সর্বোচ্চ ধারাবাহিকতা' : 'Longest streak',
                      value: loading ? '...' : '${localizeDigits(longest, s.lang)} ${bn ? 'দিন' : 'days'}',
                      icon: Icons.emoji_events_rounded, tint: const Color(0xFFB58AE8)),
                  ],
                ),
                const SizedBox(height: 10),
                FutureBuilder<int>(
                  future: AppDatabase.instance.bookmarkCount().catchError((_) => 0),
                  builder: (context, count) => Material(
                    color: theme.colorScheme.surface,
                    borderRadius: BorderRadius.circular(18),
                    child: InkWell(
                      key: const Key('saved_bookmarks_entry'),
                      borderRadius: BorderRadius.circular(18),
                      onTap: () async {
                        await Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => const SavedBookmarksScreen(),
                          ),
                        );
                        if (mounted) setState(() {});
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: theme.colorScheme.outlineVariant.withOpacity(0.55)),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.bookmark_added_rounded, color: Color(0xFFE0A43A)),
                            const SizedBox(width: 12),
                            Expanded(child: Text(bn ? 'সংরক্ষিত বুকমার্ক' : 'Saved bookmarks',
                              style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600))),
                            Text(count.connectionState == ConnectionState.waiting ? '...' : localizeDigits(count.data ?? 0, s.lang),
                              style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                            const SizedBox(width: 4),
                            Icon(Icons.chevron_right_rounded, color: theme.colorScheme.onSurfaceVariant),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 5),
                Text(bn
                  ? 'সময় ও পড়ার হিসাব কুরআন রিডার ব্যবহারের ভিত্তিতে গণনা করা হয়।'
                  : 'Time and reading totals are based on Quran reader activity.',
                  style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
              ],
            );
          },
        ),
        const SizedBox(height: 16),
        Text(s.lang == 'bn' ? 'সেটিংস' : 'Settings', style: theme.textTheme.titleMedium),
        Card(child: Column(children: [
          Consumer(builder: (context, ref, _) {
            final cities = ref.watch(homeCitiesProvider); final id = prefs.getString('home_city') ?? 'dhaka';
            final name = cities.valueOrNull?.where((x) => x.id == id).firstOrNull?.name(s.lang) ?? 'Dhaka';
            return ListTile(leading: const Icon(Icons.location_on), title: Text(s.lang == 'bn' ? 'অবস্থান / জেলা' : 'Location / District'), subtitle: Text(name), onTap: cities.valueOrNull == null ? null : () => _location(cities.valueOrNull!));
          }),
          ListTile(leading: const Icon(Icons.language), title: Text(t('language')), trailing: SegmentedButton<String>(showSelectedIcon: false, segments: const [ButtonSegment(value: 'bn', label: Text('বাংলা')), ButtonSegment(value: 'en', label: Text('EN'))], selected: {s.lang}, onSelectionChanged: (v) => n.setLang(v.first))),
          ListTile(leading: const Icon(Icons.dark_mode), title: Text(t('theme')), trailing: DropdownButton<ThemeMode>(value: s.themeMode, underline: const SizedBox.shrink(), items: [DropdownMenuItem(value: ThemeMode.system, child: Text(t('theme_system'))), DropdownMenuItem(value: ThemeMode.light, child: Text(t('theme_light'))), DropdownMenuItem(value: ThemeMode.dark, child: Text(t('theme_dark')))], onChanged: (v) { if (v != null) n.setThemeMode(v); })),
        ])),
        const SizedBox(height: 16),
        Text(s.lang == 'bn' ? 'অ্যাকাউন্ট' : 'Account', style: theme.textTheme.titleMedium),
        Card(
          child: ListTile(
            key: const Key('more_login'),
            leading: const Icon(Icons.account_circle_outlined),
            title: Text(s.lang == 'bn' ? 'লগইন / অ্যাকাউন্ট' : 'Login / Account'),
            subtitle: Text(s.lang == 'bn'
                ? 'Google অথবা মোবাইল নম্বর দিয়ে প্রবেশ করুন'
                : 'Sign in with Google or your mobile number'),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const AccountScreen(),
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(s.lang == 'bn' ? 'সহায়তা ও অনুদান' : 'Support', style: theme.textTheme.titleMedium),
        Card(child: Column(children: [
          ListTile(leading: const Icon(Icons.support_agent), title: Text(s.lang == 'bn' ? 'যোগাযোগ করুন' : 'Contact Us'), onTap: _contact),
          ListTile(key: const Key('more_donate'), leading: const Icon(Icons.volunteer_activism), title: Text(s.lang == 'bn' ? 'অনুদান / Donate' : 'Donate'), onTap: _donate),
        ])),
        const SizedBox(height: 24),
        Text(t('font_size'), style: theme.textTheme.titleMedium),
        Slider(
          value: s.fontScale,
          min: 0.85,
          max: 1.4,
          divisions: 11,
          onChanged: n.setFontScale,
        ),
      ]),
    );
  }
}
