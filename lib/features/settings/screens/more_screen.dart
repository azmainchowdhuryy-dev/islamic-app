import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import '../../../core/database/app_database.dart';
import '../../home/screens/home_screen.dart';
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

  Future<void> _showQuranSources() async {
    final bn = ref.read(settingsProvider).lang == 'bn';
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(bn ? 'কুরআনের তথ্যসূত্র ও স্বীকৃতি' : 'Quran sources and credits'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(bn ? 'আরবি পাঠ' : 'Arabic text',
                  style: const TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              const Text('Tanzil Quran Text (Uthmani, Version 1.1). Copyright © 2007-2021 Tanzil Project. CC BY 3.0.'),
              const SizedBox(height: 10),
              Text(bn ? 'বাংলা অনুবাদ ও টীকা' : 'Bengali translation and notes',
                  style: const TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              const Text('ড. আবূ বকর মুহাম্মাদ যাকারিয়া, QuranEnc.com, সংস্করণ 1.1.1.'),
              const SizedBox(height: 10),
              Text(bn ? 'বাংলা প্রতিবর্ণায়ন' : 'Bengali pronunciation aid',
                  style: const TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              Text(bn
                  ? 'বাংলাদেশের ধর্ম বিষয়ক মন্ত্রণালয়ের Al-Quran: Digital প্রকল্পে আরবি-বাংলা ই-বুকে বাংলা প্রতিবর্ণায়ন প্রকাশিত হয়েছে। অ্যাপে কেবল যাচাইকৃত লিখিত পাঠই দেখানো হবে। কোনো আয়াতের যাচাইকৃত পাঠ না থাকলে ভুল লেখা দেখানোর বদলে তা জানানো হবে। বাংলা প্রতিবর্ণায়ন উচ্চারণ শেখার সহায়ক, তাজবিদ শেখার বিকল্প নয়।'
                  : 'The Ministry of Religious Affairs, Bangladesh publishes Bengali transliteration in its Arabic-Bengali Quran e-book. The app will show only verified written text. Unverified verses remain clearly marked rather than being generated. This aid does not replace learning tajwid from a qualified teacher.'),
              const SizedBox(height: 10),
              Text(bn ? 'সরকারি প্রতিবর্ণায়ন নীতিমালা' : 'Official transliteration policy',
                  style: const TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              Text(bn
                  ? 'বাংলা হরফে আরবি ধ্বনির সব পার্থক্য শতভাগ প্রকাশ করা যায় না।'
                  : 'Bengali script cannot represent every Arabic pronunciation distinction with complete accuracy.'),
              const SizedBox(height: 10),
              Text(bn ? 'তিলাওয়াত' : 'Recitation',
                  style: const TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              const Text('Alafasy recitation audio, Quran Foundation verse audio service.'),
              const SizedBox(height: 12),
              const SelectableText('https://tanzil.net'),
              const SelectableText('https://quranenc.com/bn/browse/bengali_zakaria'),
              const SelectableText('https://www.quran.gov.bd/'),
              const SelectableText('https://www.quran.gov.bd/quran/pdf/ab/files/fab.pdf'),
              const SelectableText('https://www.quran.gov.bd/common/doc/Nitimala-Final.pdf'),
              const SelectableText('https://quran.foundation/'),
            ],
          ),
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
        Text(s.lang == 'bn' ? 'অ্যাক্টিভিটি' : 'Activity', style: theme.textTheme.titleMedium),
        FutureBuilder<Map<String, int>>(future: QuranActivityTracker.instance.summary(), builder: (context, snap) {
          final d = snap.data ?? const <String, int>{}; final bn = s.lang == 'bn';
          return Card(child: Column(children: [
            _metric(bn ? 'আজকের সময়' : 'Today activity', _duration(d['todaySeconds'] ?? 0, bn), Icons.today),
            _metric(bn ? 'মোট সময়' : 'Lifetime activity', _duration(d['lifetimeSeconds'] ?? 0, bn), Icons.timer),
            _metric(bn ? 'বর্তমান স্ট্রিক' : 'Current streak', localizeDigits(d['currentStreak'] ?? 0, s.lang), Icons.local_fire_department),
            _metric(bn ? 'সর্বোচ্চ স্ট্রিক' : 'Top streak', localizeDigits(d['longestStreak'] ?? 0, s.lang), Icons.emoji_events),
            _metric(bn ? 'স্বতন্ত্র আয়াত' : 'Distinct ayahs read', localizeDigits(d['ayahCount'] ?? 0, s.lang), Icons.menu_book),
            FutureBuilder<int>(future: AppDatabase.instance.bookmarkCount().catchError((_) => 0), builder: (context, count) => _metric(bn ? 'বুকমার্ক' : 'Bookmarks', localizeDigits(count.data ?? 0, s.lang), Icons.bookmark)),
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
        Text(s.lang == 'bn' ? 'সম্পর্কিত ও তথ্যসূত্র' : 'About and sources', style: theme.textTheme.titleMedium),
        Card(
          child: ListTile(
            leading: const Icon(Icons.menu_book_outlined),
            title: Text(s.lang == 'bn' ? 'কুরআনের তথ্যসূত্র' : 'Quran sources and credits'),
            subtitle: Text(s.lang == 'bn'
                ? 'আরবি পাঠ, অনুবাদ, বাংলা উচ্চারণ ও তিলাওয়াতের উৎস'
                : 'Sources for Arabic text, translation, pronunciation and recitation'),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: _showQuranSources,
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
