import 'dart:convert';
import 'dart:io';
import 'package:islamic_app/features/hadith/screens/hadith_detail_screen.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:islamic_app/core/localization/noori_labels.dart';
import 'package:islamic_app/core/services/noor_notification_service.dart';
import 'package:islamic_app/features/quran/screens/short_surahs_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'Every published hadith and dua opens a named reference, skipping unrelated links',
    () {
      for (final name in ['hadith', 'dua']) {
        final content =
            jsonDecode(File('assets/data/$name.json').readAsStringSync())
                as List;
        for (final record in content.where(
          (item) => item['verified'] == true,
        )) {
          final targets = SourceLinks.urls(record['verified_by'] as String);
          expect(targets, isNotEmpty, reason: record['id'] as String);
          for (final target in targets) {
            expect(Uri.parse(target).host, isIn(['quran.com', 'sunnah.com']));
          }
        }
      }
      expect(SourceLinks.urls('https://quran.com.example.org/2/1'), isEmpty);
    },
  );
  test(
    'Verse notes skip the introduction, keep whole sentences and do not invent text',
    () async {
      const samples =
          '[১] ভূমিকা।\n[২] অন্য তথ্য।\n<b>শিরোনাম</b>\n[১] প্রথম বাক্য। দ্বিতীয় বাক্যটি এখানে বড়।';
      expect(buildShortTafsir(samples, maxLength: 16), 'প্রথম বাক্য।');
      expect(
        buildShortTafsir(
          'One complete sentence. More text here.',
          maxLength: 23,
        ),
        'One complete sentence.',
      );
      expect(
        buildShortTafsir(
          'A very long sentence without a full stop',
          maxLength: 10,
        ),
        isEmpty,
      );
      expect(buildShortTafsir('  '), isEmpty);
      final note = (await loadSurahByNumber(2)).verses.first.translationNotes;
      final excerpt = buildShortTafsir(note);
      expect(excerpt, startsWith('আলিফ, লাম, মীম'));
      expect(note, contains(excerpt));
      expect(excerpt.length, lessThanOrEqualTo(190));
    },
  );

  test('Dashboard languages keep Urdu and Arabic distinct', () {
    expect(uiLabel('ar', 'Tomorrow'), 'غدًا');
    expect(uiLabel('ur', 'Tomorrow'), 'کل');
    for (final lang in ['bn', 'ur', 'hi', 'ar']) {
      for (final action in [
        'Notification status',
        'Next reminder',
        'App health',
        'Tafsir & notes',
        'Sign in with Google',
        'My worship and congregation',
      ]) {
        expect(uiLabel(lang, action), isNot(action));
      }
    }
  });

  test(
    'Reminder status reads pending prayers, tests after 60s, respects channel and exact access',
    () async {
      AndroidFlutterLocalNotificationsPlugin.registerWith();
      SharedPreferences.setMockInitialValues({
        'home_city': 'dhaka',
        'lang': 'en',
        'notifications_prayer_enabled': true,
      });
      final prefs = await SharedPreferences.getInstance();
      final service = NoorNotificationService.instance;
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      const channel = MethodChannel(
        'dexterous.com/flutter/local_notifications',
      );
      bool allowed = true, precise = true, blockedChannel = false;
      final at = DateTime.now().millisecondsSinceEpoch + 3600000;
      final scheduled = <Map>[];
      final pending = [
        {'id': 10001, 'payload': 'prayer|isha|${at + 1000}'},
        {'id': 10000, 'payload': 'prayer|maghrib|$at'},
        {'id': 10003, 'payload': 'prayer|asr|123'},
        {'id': 39992, 'payload': 'prayer|asr|${at - 1000}'},
        {'id': 10005, 'payload': 'other'},
      ];
      messenger.setMockMethodCallHandler(channel, (call) async {
        switch (call.method) {
          case 'initialize':
            return true;
          case 'getNotificationAppLaunchDetails':
            return null;
          case 'pendingNotificationRequests':
            return pending;
          case 'canScheduleExactNotifications':
            return precise;
          case 'getNotificationChannels':
            return [
              if (blockedChannel)
                {
                  'id': 'noor_reminders',
                  'name': 'Noori',
                  'importance': 0,
                  'showBadge': true,
                  'bypassDnd': false,
                  'playSound': true,
                  'enableLights': false,
                  'enableVibration': true,
                  'ledColor': 0,
                  'audioAttributesUsage': 5,
                },
            ];
          case 'areNotificationsEnabled':
          case 'requestNotificationsPermission':
            return allowed;
          case 'zonedSchedule':
            scheduled.add(call.arguments as Map);
            return null;
          default:
            fail('Unexpected method ${call.method}');
        }
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      final state = await service.status(prefs);
      expect(state.time?.millisecondsSinceEpoch, at);
      expect(state.name, 'Maghrib');
      expect(state.allowed, isTrue);
      expect(state.exact, isTrue);
      final before = DateTime.now().toUtc();
      expect(await service.delayedTest('bn'), isTrue);
      final first = scheduled.single;
      final due =
          DateTime.parse(first['scheduledDateTimeISO8601'] as String).toUtc();
      expect(
        due.difference(before).inMilliseconds,
        inInclusiveRange(59000, 62000),
      );
      expect(first['id'], 39992);
      expect(first['platformSpecifics']['scheduleMode'], 'exactAllowWhileIdle');
      precise = false;
      expect((await service.status(prefs)).exact, isFalse);
      expect(await service.delayedTest('ur'), isTrue);
      expect(
        scheduled.last['platformSpecifics']['scheduleMode'],
        'inexactAllowWhileIdle',
      );
      blockedChannel = true;
      expect((await service.status(prefs)).allowed, isFalse);
      expect(await service.delayedTest('hi'), isFalse);
      blockedChannel = false;
      allowed = false;
      expect((await service.status(prefs)).time, isNull);
      expect(await service.delayedTest('en'), isFalse);
      expect(scheduled.length, 2);
      allowed = true;
      await prefs.setBool('notifications_prayer_enabled', false);
      expect((await service.status(prefs)).time, isNull);
    },
  );
}
