import 'ramadan_schedule.dart';
import '../../features/settings/services/quran_activity_tracker.dart'
    show widgetQuran;
import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'dart:convert';
import '../localization/bn_digits.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/timezone.dart' as tz;

import '../time/prayer_clock.dart';
import '../localization/app_strings.dart';
import 'friday_reminders.dart';
import 'companion_schedule.dart';
import '../localization/noori_labels.dart';
import '../../features/settings/screens/personal_reminders.dart';
import 'prayer_reminder_schedule.dart';
import '../../features/home/widgets/friday_home_card.dart';
import '../../features/home/widgets/friday_kahf_dialog.dart';
import '../../features/home/models/home_city.dart';
import '../../features/home/models/prayer_location_preferences.dart';
import '../navigation/noor_navigator.dart';
import '../../features/hadith/screens/hadith_dua_screen.dart';
import '../../features/home/services/prayer_calculator.dart';

/// Schedules reminders on the selected location’s local clock.
class NoorNotificationService {
  NoorNotificationService._();

  static final NoorNotificationService instance = NoorNotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;
  String? _pendingPayload;
  Future<void> _syncQueue = Future<void>.value();

  static const int _prayerIdBase = 10000;
  static const int _prayerScheduleDays = 30;
  static const int _morningReminderId = 30001;
  static const int _eveningReminderId = 30002;

  Future<void> initialize() async {
    if (_initialized) return;
    ensurePrayerZones();
    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher_v4'),
    );
    try {
      await _plugin.initialize(
        settings,
        onDidReceiveNotificationResponse:
            (response) => openNotificationPayload(response.payload),
      );
    } on MissingPluginException {
      // Widget tests and unsupported platforms may not register the Android plugin.
      return;
    }
    try {
      final launchDetails = await _plugin.getNotificationAppLaunchDetails();
      if (launchDetails?.didNotificationLaunchApp == true) {
        final payload = launchDetails?.notificationResponse?.payload;
        if (_isNavigable(payload)) _pendingPayload = payload;
      }
    } on MissingPluginException {
      // Ignore launch details where the platform plugin is unavailable.
    }
    _initialized = true;
  }

  bool _isNavigable(String? payload) =>
      payload == 'morning_evening_adhkar' ||
      payload == 'personal_dua' ||
      payload == 'islamic_calendar' ||
      payload == 'mosque' ||
      payload == fridayDarudPayload ||
      payload == fridayKahfPayload;

  void openNotificationPayload(String? payload) {
    if (!_isNavigable(payload)) return;
    final navigator = noorNavigatorKey.currentState;
    if (navigator == null) {
      _pendingPayload = payload;
      return;
    }
    _pendingPayload = null;
    navigator.push(
      MaterialPageRoute<void>(
        builder:
            (_) => Consumer(
              builder: (context, ref, _) {
                final language = ref.watch(stringsProvider).lang;
                return switch (payload) {
                  'personal_dua' => const PersonalDuas(),
                  'islamic_calendar' => const IslamicDays(),
                  'mosque' => const MyMosques(),
                  fridayDarudPayload => FridayDarudScreen(
                    bengali: language == 'bn',
                  ),
                  fridayKahfPayload => FridayKahfReader(language: language),
                  _ => const HadithDuaScreen(
                    section: HadithDuaSection.morningEveningDua,
                  ),
                };
              },
            ),
      ),
    );
  }

  void consumePendingNotificationNavigation() {
    final payload = _pendingPayload;
    if (payload != null) openNotificationPayload(payload);
  }

  Future<bool> _channelAllowed(
    AndroidFlutterLocalNotificationsPlugin android,
  ) async {
    final channels = await android.getNotificationChannels();
    return !(channels?.any(
          (channel) =>
              channel.id == 'noor_reminders' &&
              channel.importance == Importance.none,
        ) ??
        false);
  }

  Future<bool> requestPermission() async {
    await initialize();
    try {
      final android =
          _plugin
              .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin
              >();
      final granted = await android?.requestNotificationsPermission();
      return granted == true &&
          android != null &&
          await _channelAllowed(android);
    } on MissingPluginException {
      return false;
    }
  }

  Future<({bool allowed, bool exact, String? name, DateTime? time})> status(
    SharedPreferences prefs,
  ) async {
    await initialize();
    final android = _android;
    if (android == null)
      throw const FormatException('No Android notification service');
    await _syncQueue;
    final appAllowed = await android.areNotificationsEnabled() ?? false;
    final allowed = appAllowed && await _channelAllowed(android);
    final exact = await exactAllowed();
    String? name;
    DateTime? time;
    if (allowed && prefs.getBool('notifications_prayer_enabled') == true) {
      final city = await _selectedCity(prefs);
      final zone = prayerZone(city.timeZone ?? 'Asia/Dhaka');
      for (final request in await _plugin.pendingNotificationRequests()) {
        if (request.id < _prayerIdBase ||
            request.id >= _prayerIdBase + _prayerScheduleDays * 5)
          continue;
        final parts = request.payload?.split('|');
        if (parts == null || parts.length != 3 || parts.first != 'prayer')
          continue;
        final ms = int.tryParse(parts[2]);
        if (ms == null || ms <= DateTime.now().millisecondsSinceEpoch) continue;
        if (time == null || ms < time.millisecondsSinceEpoch) {
          time = tz.TZDateTime.fromMillisecondsSinceEpoch(zone, ms);
          name = AppStrings(prefs.getString('lang') ?? 'bn').t(parts[1]);
        }
      }
    }
    return (allowed: allowed, exact: exact, name: name, time: time);
  }

  Future<bool> delayedTest(String lang) async {
    await initialize();
    if (!await requestPermission()) return false;
    ensurePrayerZones();
    final at = tz.TZDateTime.now(
      prayerZone('UTC'),
    ).add(const Duration(minutes: 1));
    final body = switch (lang) {
      'bn' => 'এক মিনিটের পরীক্ষামূলক রিমাইন্ডার',
      'hi' => 'परीक्षण सूचना',
      'ar' => 'تنبيه تجريبي',
      'ur' => 'آزمائشی یاد دہانی',
      _ => extraLabel(lang, 'Test reminder'),
    };
    Future<void> send(bool exact) => _plugin.zonedSchedule(
      39992,
      'Noori',
      body,
      at,
      _notificationDetails,
      androidScheduleMode:
          exact
              ? AndroidScheduleMode.exactAllowWhileIdle
              : AndroidScheduleMode.inexactAllowWhileIdle,
    );
    try {
      await send(await exactAllowed());
    } on PlatformException catch (e) {
      if (e.code != 'exact_alarms_not_permitted') rethrow;
      await send(false);
    }
    return true;
  }

  Future<bool> testAlert(bool bn) async {
    if (!await requestPermission()) return false;
    await _plugin.show(
      39991,
      'Noori',
      bn ? 'পরীক্ষামূলক রিমাইন্ডার' : 'Test reminder',
      _notificationDetails,
    );
    return true;
  }

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
  Future<bool> exactAllowed() async =>
      await _android?.canScheduleExactNotifications() ?? false;
  Future<bool> requestExact() async =>
      await _android?.requestExactAlarmsPermission() ?? false;

  Future<void> updateWidget(SharedPreferences prefs, HomeCity city) async {
    final opts = prayerSettingsFor(prefs, city);
    final bn = (prefs.getString('lang') ?? 'bn') == 'bn';
    final lang = prefs.getString('lang') ?? 'bn';
    final zone = prayerZone(city.timeZone ?? 'Asia/Dhaka');
    final now = tz.TZDateTime.now(zone);
    final days = <Map<String, Object>>[];
    final mosque = MosqueTimes.load(prefs, city.id);
    final show =
        prefs.getBool('jamaat_widget_${activeMosque(prefs, city.id)}') == true;
    final jamaat = <Map<String, Object>>[];
    for (var i = 0; i < 32; i++) {
      final date = prayerDate(now, i);
      final start = tz.TZDateTime(zone, date.year, date.month, date.day);
      final end = tz.TZDateTime(zone, date.year, date.month, date.day + 1);
      final entries =
          DailyPrayerTimes.calculate(
            latitude: city.lat,
            longitude: city.lng,
            date: date,
            hanafi: opts.hanafi,
            method: opts.method,
            timeZone: zone.name,
          ).entries();
      final events = <Map<String, Object>>[];
      for (final e in entries) {
        final t = e.value;
        final hour = t.hour.toString().padLeft(2, '0');
        final clock = '$hour:${t.minute.toString().padLeft(2, "0")}';
        events.add({
          'at': t.millisecondsSinceEpoch,
          'name': AppStrings(lang).t(e.key),
          'time': localizeDigits(clock, bn ? 'bn' : 'en'),
        });
      }
      if (show)
        for (final (minute, key) in mosque.events(date)) {
          final at = mosqueInstant(zone, date, minute);
          if (at == null) continue;
          jamaat.add({
            'at': at.millisecondsSinceEpoch,
            'label':
                '${prayerN(lang, key)} ${jamaatLabel(lang)} ${AppStrings(lang).digits(wallTime(minute))}',
          });
        }
      days.add({
        if (islamicEvent(date, prefs.getInt('hijri_offset') ?? 0, lang).month ==
            9) ...{
          'suhoor': mealName('end', lang),
          'iftar': mealName('iftar', lang),
        },
        'start': start.millisecondsSinceEpoch,
        'end': end.millisecondsSinceEpoch,
        'events': events,
      });
    }
    await const MethodChannel('noori/widget').invokeMethod<void>(
      'update',
      jsonEncode({
        'quran': widgetQuran(prefs),
        'bn': bn,
        'lang': lang,
        'city': city.name(lang),
        if (show) 'jamaat': jamaat,
        'days': days,
      }),
    );
  }

  Future<void> syncFromPreferences(SharedPreferences prefs) {
    // Do not let an earlier city/method sync recreate reminders after a
    // later sync has disabled them or moved them to another time zone.
    final sync = _syncQueue.then((_) => _applyPreferences(prefs));
    _syncQueue = sync.then<void>((_) {}, onError: (Object _, StackTrace __) {});
    return sync;
  }

  Future<void> _applyPreferences(SharedPreferences prefs) async {
    await initialize();
    if (!_initialized) return;
    try {
      final adhkarEnabled =
          prefs.getBool('notifications_adhkar_enabled') ?? false;
      final prayerEnabled =
          prefs.getBool('notifications_prayer_enabled') ?? false;
      final weeklyEnabled = fridayRemindersEnabled(prefs);
      final city = await _selectedCity(prefs);
      try {
        await updateWidget(prefs, city);
      } on MissingPluginException {
        // The home screen widget is Android-only.
      } on PlatformException {
        debugPrint('Widget update unavailable');
      }
      if (weeklyEnabled) {
        await _scheduleFridayReminders(
          city,
          language: prefs.getString('lang') ?? 'bn',
          bn: (prefs.getString('lang') ?? 'bn') == 'bn',
        );
      } else {
        for (final reminder in FridayReminder.values) {
          await _plugin.cancel(reminder.id);
        }
      }
      if (adhkarEnabled) {
        await scheduleAdhkarReminders(
          language: prefs.getString('lang') ?? 'bn',
          morningHour: prefs.getInt('adhkar_morning_hour') ?? 6,
          morningMinute: prefs.getInt('adhkar_morning_minute') ?? 0,
          eveningHour: prefs.getInt('adhkar_evening_hour') ?? 18,
          eveningMinute: prefs.getInt('adhkar_evening_minute') ?? 0,
          timeZone: city.timeZone,
          bn: (prefs.getString('lang') ?? 'bn') == 'bn',
        );
      } else {
        await _plugin.cancel(_morningReminderId);
        await _plugin.cancel(_eveningReminderId);
      }

      if (prayerEnabled) {
        await _schedulePrayerNotificationsFromPreferences(prefs, city);
      } else {
        await _cancelPrayerNotifications();
      }
      await _scheduleExtras(prefs, city);
      await const MethodChannel('noori/widget').invokeMethod<void>('synced');
    } on MissingPluginException {
      // Keep notification preferences usable on unsupported platforms.
      if (defaultTargetPlatform == TargetPlatform.android) rethrow;
    }
  }

  Future<void> _scheduleExtras(SharedPreferences p, HomeCity city) async {
    final lang = p.getString('lang') ?? 'bn';
    final extra = planExtras(
      p,
      city.id,
      prayerZone(city.timeZone ?? 'Asia/Dhaka'),
      DateTime.now(),
    );
    extra.addAll(mealAlerts(p, city, DateTime.now()));
    var id = 40000;
    bool precise = extra.isNotEmpty && await exactAllowed();
    for (final e in extra) {
      if (!e.time.isAfter(DateTime.now())) continue;
      Future<void> schedule(bool exact) => _plugin.zonedSchedule(
        id,
        e.title,
        e.text,
        e.time,
        _notificationDetails,
        payload: e.payload,
        androidScheduleMode:
            exact
                ? AndroidScheduleMode.exactAllowWhileIdle
                : AndroidScheduleMode.inexactAllowWhileIdle,
      );
      try {
        await schedule(precise);
      } on PlatformException catch (err) {
        if (!precise || err.code != 'exact_alarms_not_permitted') rethrow;
        precise = false;
        await schedule(false);
      }
      id++;
    }
    // One repeating alarm per time slot, with no private text in the payload.
    final slots =
        PersonalPrayer.read(
            p,
          ).map((v) => v.minute).whereType<int>().toSet().toList()
          ..sort();
    for (final n in slots) {
      await _scheduleDaily(
        id: id++,
        hour: n ~/ 60,
        minute: n % 60,
        title: 'Noori',
        timeZone: city.timeZone,
        payload: 'personal_dua',
        body: inLang(
          lang,
          'আপনার দোয়ার সময় হয়েছে।',
          'Time for your personal dua.',
          'आपकी दुआ का समय है।',
          'آپ کی دعا کا وقت ہے۔',
          'حان وقت الدعاء.',
        ),
      );
    }
    for (final old in await _plugin.pendingNotificationRequests()) {
      if (old.id >= id && old.id < 42000) await _plugin.cancel(old.id);
    }
    await p.setBool(
      'notifications_extras_active',
      renewCompanionSchedule(p, city.id) || mealEnabled(p),
    );
  }

  Future<void> _scheduleFridayReminders(
    HomeCity city, {
    required String language,
    required bool bn,
  }) async {
    final zone = prayerZone(city.timeZone ?? 'Asia/Dhaka');
    final now = DateTime.now();
    var precise = await exactAllowed();
    for (final reminder in FridayReminder.values) {
      // Stable IDs replace existing alerts when the selected city changes.
      Future<void> schedule(bool exact) => _plugin.zonedSchedule(
        reminder.id,
        fridayCopy(reminder, language)?.$1 ?? reminder.title(bn),
        fridayCopy(reminder, language)?.$2 ?? reminder.body(bn),
        reminder.nextAfter(now, zone),
        _fridayNotificationDetails,
        payload: reminder.payload,
        androidScheduleMode:
            exact
                ? AndroidScheduleMode.exactAllowWhileIdle
                : AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
      );
      try {
        await schedule(precise);
      } on PlatformException catch (err) {
        if (!precise || err.code != 'exact_alarms_not_permitted') rethrow;
        precise = false;
        await schedule(false);
      }
    }
  }

  Future<void> scheduleAdhkarReminders({
    String language = 'en',
    required int morningHour,
    required int morningMinute,
    required int eveningHour,
    required int eveningMinute,
    String? timeZone,
    bool bn = true,
  }) async {
    await initialize();
    await _scheduleDaily(
      id: _morningReminderId,
      hour: morningHour,
      minute: morningMinute,
      title:
          adhkarCopy(language, true)?.$1 ??
          (bn ? 'সকালের যিকিরের সময়' : 'Morning adhkar reminder'),
      body:
          adhkarCopy(language, true)?.$2 ??
          (bn
              ? 'সকালের মাসনুন যিকির ও দোয়া পড়ে নিন।'
              : 'Read the morning adhkar and duas.'),
      payload: 'morning_evening_adhkar',
      timeZone: timeZone,
    );
    await _scheduleDaily(
      id: _eveningReminderId,
      hour: eveningHour,
      minute: eveningMinute,
      title:
          adhkarCopy(language, false)?.$1 ??
          (bn ? 'সন্ধ্যার যিকিরের সময়' : 'Evening adhkar reminder'),
      body:
          adhkarCopy(language, false)?.$2 ??
          (bn
              ? 'সন্ধ্যার মাসনুন যিকির ও দোয়া পড়ে নিন।'
              : 'Read the evening adhkar and duas.'),
      payload: 'morning_evening_adhkar',
      timeZone: timeZone,
    );
  }

  Future<void> _scheduleDaily({
    required int id,
    required int hour,
    required int minute,
    required String title,
    required String body,
    String? payload,
    String? timeZone,
  }) async {
    final zone = prayerZone(timeZone ?? 'Asia/Dhaka');
    final now = tz.TZDateTime.now(zone);
    var scheduled = tz.TZDateTime(
      zone,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );
    if (!scheduled.isAfter(now)) {
      scheduled = tz.TZDateTime(
        zone,
        now.year,
        now.month,
        now.day + 1,
        hour,
        minute,
      );
    }
    await _plugin.zonedSchedule(
      id,
      title,
      body,
      scheduled,
      _notificationDetails,
      payload: payload,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  Future<HomeCity> _selectedCity(SharedPreferences prefs) async {
    final countries = await loadPrayerCountries();
    final cityId = prefs.getString('home_city') ?? 'dhaka';
    final cities = countries.expand((country) => country.cities);
    return cities.firstWhere(
      (city) => city.id == cityId,
      orElse: () => cities.firstWhere((city) => city.id == 'dhaka'),
    );
  }

  Future<void> _schedulePrayerNotificationsFromPreferences(
    SharedPreferences prefs,
    HomeCity city,
  ) async {
    final options = prayerSettingsFor(prefs, city);
    await schedulePrayerNotifications(
      disabled: {
        for (final key in ['fajr', 'dhuhr', 'asr', 'maghrib', 'isha'])
          if (prefs.getBool('alert_$key') == false) key,
      },
      leads: {for (final name in prayersN) name: prayerLead(prefs, name)},
      latitude: city.lat,
      longitude: city.lng,
      hanafi: options.hanafi,
      method: options.method,
      timeZone: city.timeZone,
      language: prefs.getString('lang'),
      bn: (prefs.getString('lang') ?? 'bn') == 'bn',
    );
  }

  Future<void> schedulePrayerNotifications({
    Set<String> disabled = const {},
    int lead = 0,
    Map<String, int> leads = const {},
    required double latitude,
    required double longitude,
    required bool hanafi,
    required PrayerCalculation method,
    String? timeZone,
    String? language,
    bool bn = true,
  }) async {
    await initialize();
    final reminders = planPrayerReminders(
      now: DateTime.now(),
      latitude: latitude,
      longitude: longitude,
      hanafi: hanafi,
      method: method,
      days: _prayerScheduleDays,
      timeZone: timeZone,
    ).toList(growable: false);
    // Reuse stable IDs. Keep previous alarms until replacements have succeeded.
    final keep = <int>{};
    var exact = await exactAllowed();
    for (final reminder in reminders) {
      if (disabled.contains(reminder.prayer)) continue;
      final at = reminder.time.subtract(
        Duration(minutes: leads[reminder.prayer] ?? lead),
      );
      // Do not recreate a prayer that elapsed while replacing the schedule.
      if (!at.isAfter(DateTime.now())) continue;
      final name =
          language != null
              ? AppStrings(language).t(reminder.prayer)
              : _prayerName(reminder.prayer, bn);
      final id = _prayerIdBase + reminder.dayOffset * 5 + reminder.prayerIndex;
      keep.add(id);
      Future<void> schedule(bool precise) => _plugin.zonedSchedule(
        id,
        extensionLocales.contains(language)
            ? '${extraLabel(language!, "Prayer reminder")} · $name'
            : language == 'ar'
            ? 'تذكير بصلاة $name'
            : language == 'hi'
            ? 'नमाज़ की याद: $name'
            : language == 'ur'
            ? 'نماز کی یاد دہانی: $name'
            : bn
            ? 'নামাজের রিমাইন্ডার: $name'
            : 'Prayer reminder: $name',
        extensionLocales.contains(language)
            ? extraLabel(language!, 'Check the prayer time in Noori.')
            : language == 'ar'
            ? 'راجع وقت صلاة $name في نوري.'
            : language == 'hi'
            ? 'नूरी में $name का वक़्त देखें।'
            : language == 'ur'
            ? 'نوری میں $name کا وقت دیکھیں۔'
            : bn
            ? 'নূরীতে $name ওয়াক্তের সময়সূচি দেখে নিন।'
            : 'Check the $name prayer time in Noori.',
        at,
        _notificationDetails,
        payload: 'prayer|${reminder.prayer}|${at.millisecondsSinceEpoch}',
        androidScheduleMode:
            precise
                ? AndroidScheduleMode.exactAllowWhileIdle
                : AndroidScheduleMode.inexactAllowWhileIdle,
      );
      try {
        await schedule(exact);
      } on PlatformException catch (e) {
        if (!exact || e.code != 'exact_alarms_not_permitted') rethrow;
        exact = false;
        await schedule(false);
      }
    }
    await _cancelPrayerNotifications(keep);
  }

  String _prayerName(String key, bool bn) => switch (key) {
    'fajr' => bn ? 'ফজর' : 'Fajr',
    'dhuhr' => bn ? 'যোহর' : 'Dhuhr',
    'asr' => bn ? 'আসর' : 'Asr',
    'maghrib' => bn ? 'মাগরিব' : 'Maghrib',
    'isha' => bn ? 'এশা' : 'Isha',
    _ => key,
  };

  Future<void> _cancelPrayerNotifications([Set<int> keep = const {}]) async {
    final pending = await _plugin.pendingNotificationRequests();
    for (final request in pending) {
      if (!keep.contains(request.id) &&
          request.id >= _prayerIdBase &&
          request.id < _prayerIdBase + _prayerScheduleDays * 5) {
        await _plugin.cancel(request.id);
      }
    }
  }

  static const NotificationDetails _fridayNotificationDetails =
      NotificationDetails(
        android: AndroidNotificationDetails(
          'noor_friday_reminders',
          'Noori Friday Reminders',
          channelDescription: 'Weekly salawat and Surah Al-Kahf reminders',
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
        ),
      );

  static const NotificationDetails _notificationDetails = NotificationDetails(
    android: AndroidNotificationDetails(
      'noor_reminders',
      'Noori Reminders',
      channelDescription: 'Prayer time and daily adhkar reminders',
      importance: Importance.high,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
    ),
  );
}
