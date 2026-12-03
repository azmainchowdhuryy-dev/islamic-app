import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import '../../../core/database/app_database.dart';
import '../../home/screens/home_screen.dart';
import '../services/quran_activity_tracker.dart';

import '../../../core/localization/app_strings.dart';
import '../../../core/services/noor_notification_service.dart';
import '../../../core/services/prefs.dart';
import '../../../core/navigation/navigation_provider.dart';
import '../../../shared/widgets/islamic_logo_widget.dart';
import '../providers/settings_provider.dart';
import 'logo_preview_screen.dart';
import '../../tools/screens/features_screen.dart';

class MoreScreen extends ConsumerStatefulWidget {
  const MoreScreen({super.key});

  @override
  ConsumerState<MoreScreen> createState() => _MoreScreenState();
}

class _MoreScreenState extends ConsumerState<MoreScreen> {
  late int _morningHour;
  late int _morningMinute;
  late int _eveningHour;
  late int _eveningMinute;

  @override
  void initState() {
    super.initState();
    final prefs = ref.read(sharedPrefsProvider);
    _morningHour = prefs.getInt('adhkar_morning_hour') ?? 6;
    _morningMinute = prefs.getInt('adhkar_morning_minute') ?? 0;
    _eveningHour = prefs.getInt('adhkar_evening_hour') ?? 18;
    _eveningMinute = prefs.getInt('adhkar_evening_minute') ?? 0;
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
    return '${shownHour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')} $period';
  }


  String _duration(int seconds, bool bn) {
    final h = seconds ~/ 3600, m = (seconds % 3600) ~/ 60;
    return bn ? toBengaliDigits(h.toString()) + ' ঘণ্টা ' + toBengaliDigits(m.toString()) + ' মিনিট' : '$h hr $m min';
  }
  Widget _metric(String label, String value, IconData icon) => ListTile(dense: true, leading: Icon(icon), title: Text(label), trailing: Text(value, style: const TextStyle(fontWeight: FontWeight.bold)));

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
      await NoorNotificationService.instance.syncFromPreferences(prefs);
      if (mounted) setState(() {});
    }
  }

  Future<void> _login() async {
    final bn = ref.read(settingsProvider).lang == 'bn';
    await showModalBottomSheet<void>(context: context, showDragHandle: true, builder: (ctx) => SafeArea(child: Padding(
      padding: const EdgeInsets.all(20), child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text(bn ? 'Guest Account' : 'Guest Account', style: Theme.of(context).textTheme.titleLarge),
        Text(bn ? 'Firebase সেটআপের পর Phone, Google ও Apple login এবং account linking চালু হবে। আপাতত স্থানীয় Guest data সংরক্ষিত থাকবে।' : 'Phone, Google, Apple sign-in and account linking will be enabled after Firebase setup. Guest data stays on this device for now.'),
        ListTile(leading: const Icon(Icons.phone), title: const Text('Phone'), enabled: false),
        ListTile(leading: const Icon(Icons.g_mobiledata), title: const Text('Google'), enabled: false),
        ListTile(leading: const Icon(Icons.apple), title: const Text('Apple'), enabled: false),
        FilledButton(onPressed: () => Navigator.pop(ctx), child: Text(bn ? 'বন্ধ করুন' : 'Close')),
      ]),
    )));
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
        Card(
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            key: const Key('more_logo_preview'),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const LogoPreviewScreen(),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  const IslamicAppLogo(size: 64),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Noor',
                          style: theme.textTheme.titleLarge,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          s.lang == 'bn'
                              ? 'ইসলামিক শিক্ষা ও ইবাদতের সঙ্গী'
                              : 'Your companion for Islamic learning and worship',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    Icons.open_in_full,
                    size: 18,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ],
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
        Text(s.lang == 'bn' ? 'অ্যাকাউন্ট' : 'Account', style: theme.textTheme.titleMedium),
        Card(child: ListTile(key: const Key('more_login'), leading: const Icon(Icons.account_circle), title: Text(s.lang == 'bn' ? 'লগইন / অ্যাকাউন্ট' : 'Login / Account'), subtitle: Text(s.lang == 'bn' ? 'Guest হিসেবে ব্যবহার করছেন' : 'Using as guest'), onTap: _login)),
        const SizedBox(height: 16),
        Text(s.lang == 'bn' ? 'অ্যাক্টিভিটি' : 'Activity', style: theme.textTheme.titleMedium),
        FutureBuilder<Map<String, int>>(future: QuranActivityTracker.instance.summary(), builder: (context, snap) {
          final d = snap.data ?? const <String, int>{}; final bn = s.lang == 'bn';
          return Card(child: Column(children: [
            _metric(bn ? 'আজকের সময়' : 'Today activity', _duration(d['todaySeconds'] ?? 0, bn), Icons.today),
            _metric(bn ? 'মোট সময়' : 'Lifetime activity', _duration(d['lifetimeSeconds'] ?? 0, bn), Icons.timer),
            _metric(bn ? 'বর্তমান স্ট্রিক' : 'Current streak', (d['currentStreak'] ?? 0).toString(), Icons.local_fire_department),
            _metric(bn ? 'সর্বোচ্চ স্ট্রিক' : 'Top streak', (d['longestStreak'] ?? 0).toString(), Icons.emoji_events),
            _metric(bn ? 'স্বতন্ত্র আয়াত' : 'Distinct ayahs read', s.digits(d['ayahCount'] ?? 0), Icons.menu_book),
            FutureBuilder<int>(future: AppDatabase.instance.bookmarkCount(), builder: (context, count) => _metric(bn ? 'বুকমার্ক' : 'Bookmarks', s.digits(count.data ?? 0), Icons.bookmark)),
          ]));
        }),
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
        Text(s.lang == 'bn' ? 'সহায়তা ও অনুদান' : 'Support', style: theme.textTheme.titleMedium),
        Card(child: Column(children: [
          ListTile(leading: const Icon(Icons.support_agent), title: Text(s.lang == 'bn' ? 'যোগাযোগ করুন' : 'Contact Us'), onTap: _contact),
          ListTile(key: const Key('more_donate'), leading: const Icon(Icons.volunteer_activism), title: Text(s.lang == 'bn' ? 'অনুদান / Donate' : 'Donate'), onTap: _donate),
        ])),
        const SizedBox(height: 24),
        Text(t('language'), style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        SegmentedButton<String>(
          segments: const [
            ButtonSegment(value: 'bn', label: Text('বাংলা')),
            ButtonSegment(value: 'en', label: Text('English')),
          ],
          selected: {s.lang},
          onSelectionChanged: (v) => n.setLang(v.first),
        ),
        const SizedBox(height: 24),
        Text(t('theme'), style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        SegmentedButton<ThemeMode>(
          segments: [
            ButtonSegment(value: ThemeMode.system, label: Text(t('theme_system'))),
            ButtonSegment(value: ThemeMode.light, label: Text(t('theme_light'))),
            ButtonSegment(value: ThemeMode.dark, label: Text(t('theme_dark'))),
          ],
          selected: {s.themeMode},
          onSelectionChanged: (v) => n.setThemeMode(v.first),
        ),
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
