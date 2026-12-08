import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/timezone.dart' as tz;

import '../time/prayer_clock.dart';
import '../localization/app_strings.dart';
import 'friday_reminders.dart';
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
    tz.setLocalLocation(tz.getLocation('Asia/Dhaka'));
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

  Future<bool> requestPermission() async {
    await initialize();
    try {
      final android =
          _plugin
              .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin
              >();
      final granted = await android?.requestNotificationsPermission();
      return granted ?? true;
    } on MissingPluginException {
      return false;
    }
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
    try {
      final adhkarEnabled =
          prefs.getBool('notifications_adhkar_enabled') ?? false;
      final prayerEnabled =
          prefs.getBool('notifications_prayer_enabled') ?? false;
      final weeklyEnabled = fridayRemindersEnabled(prefs);
      final city =
          adhkarEnabled || prayerEnabled || weeklyEnabled
              ? await _selectedCity(prefs)
              : null;
      if (weeklyEnabled && city != null) {
        await _scheduleFridayReminders(
          city,
          bn: prefs.getString('lang') != 'en',
        );
      } else {
        for (final reminder in FridayReminder.values) {
          await _plugin.cancel(reminder.id);
        }
      }
      if (adhkarEnabled) {
        await scheduleAdhkarReminders(
          morningHour: prefs.getInt('adhkar_morning_hour') ?? 6,
          morningMinute: prefs.getInt('adhkar_morning_minute') ?? 0,
          eveningHour: prefs.getInt('adhkar_evening_hour') ?? 18,
          eveningMinute: prefs.getInt('adhkar_evening_minute') ?? 0,
          timeZone: city?.timeZone,
        );
      } else {
        await _plugin.cancel(_morningReminderId);
        await _plugin.cancel(_eveningReminderId);
      }

      if (prayerEnabled && city != null) {
        await _schedulePrayerNotificationsFromPreferences(prefs, city);
      } else {
        await _cancelPrayerNotifications();
      }
    } on MissingPluginException {
      // Keep notification preferences usable in tests and on unsupported platforms.
    }
  }

  Future<void> _scheduleFridayReminders(
    HomeCity city, {
    required bool bn,
  }) async {
    final zone = prayerZone(city.timeZone ?? 'Asia/Dhaka');
    final now = DateTime.now();
    for (final reminder in FridayReminder.values) {
      // Stable IDs replace existing alerts when the selected city changes.
      await _plugin.zonedSchedule(
        reminder.id,
        reminder.title(bn),
        reminder.body(bn),
        reminder.nextAfter(now, zone),
        _fridayNotificationDetails,
        payload: reminder.payload,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
      );
    }
  }

  Future<void> scheduleAdhkarReminders({
    required int morningHour,
    required int morningMinute,
    required int eveningHour,
    required int eveningMinute,
    String? timeZone,
  }) async {
    await initialize();
    await _scheduleDaily(
      id: _morningReminderId,
      hour: morningHour,
      minute: morningMinute,
      title: 'সকালের যিকিরের সময়',
      body: 'সকালের মাসনুন যিকির ও দোয়া পড়ে নিন।',
      payload: 'morning_evening_adhkar',
      timeZone: timeZone,
    );
    await _scheduleDaily(
      id: _eveningReminderId,
      hour: eveningHour,
      minute: eveningMinute,
      title: 'সন্ধ্যার যিকিরের সময়',
      body: 'সন্ধ্যার মাসনুন যিকির ও দোয়া পড়ে নিন।',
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
      latitude: city.lat,
      longitude: city.lng,
      hanafi: options.hanafi,
      method: options.method,
      timeZone: city.timeZone,
    );
  }

  Future<void> schedulePrayerNotifications({
    required double latitude,
    required double longitude,
    required bool hanafi,
    required PrayerCalculation method,
    String? timeZone,
  }) async {
    await initialize();
    await _cancelPrayerNotifications();
    final now = prayerClock(DateTime.now(), timeZone);
    final zone = prayerZone(timeZone ?? 'Asia/Dhaka');

    for (var dayOffset = 0; dayOffset < _prayerScheduleDays; dayOffset++) {
      final date = prayerDate(now, dayOffset);
      final prayers = DailyPrayerTimes.calculate(
        latitude: latitude,
        longitude: longitude,
        date: date,
        hanafi: hanafi,
        method: method,
        timeZone: timeZone,
      );
      final entries = prayers.entries();
      for (var index = 0; index < entries.length; index++) {
        final entry = entries[index];
        final time = entry.value;
        final scheduled =
            timeZone == null
                ? tz.TZDateTime(
                  zone,
                  time.year,
                  time.month,
                  time.day,
                  time.hour,
                  time.minute,
                )
                : tz.TZDateTime.from(time, zone);
        if (!scheduled.isAfter(tz.TZDateTime.now(zone))) continue;
        await _plugin.zonedSchedule(
          _prayerIdBase + dayOffset * 5 + index,
          'নামাজের সময়: ${_prayerName(entry.key)}',
          '${_prayerName(entry.key)}-এর ওয়াক্ত শুরু হয়েছে। নামাজ আদায় করুন।',
          scheduled,
          _notificationDetails,
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        );
      }
    }
  }

  String _prayerName(String key) {
    switch (key) {
      case 'fajr':
        return 'ফজর';
      case 'dhuhr':
        return 'যোহর';
      case 'asr':
        return 'আসর';
      case 'maghrib':
        return 'মাগরিব';
      case 'isha':
        return 'ইশা';
      default:
        return key;
    }
  }

  Future<void> _cancelPrayerNotifications() async {
    final pending = await _plugin.pendingNotificationRequests();
    for (final request in pending) {
      if (request.id >= _prayerIdBase &&
          request.id < _prayerIdBase + _prayerScheduleDays * 5) {
        await _plugin.cancel(request.id);
      }
    }
  }

  static const NotificationDetails _fridayNotificationDetails =
      NotificationDetails(
        android: AndroidNotificationDetails(
          'noor_friday_reminders',
          'Noor Friday Reminders',
          channelDescription: 'Weekly salawat and Surah Al-Kahf reminders',
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
        ),
      );

  static const NotificationDetails _notificationDetails = NotificationDetails(
    android: AndroidNotificationDetails(
      'noor_reminders',
      'Noor Reminders',
      channelDescription: 'Prayer time and daily adhkar reminders',
      importance: Importance.high,
      priority: Priority.high,
      playSound: true,
      enableVibration: true,
    ),
  );
}
