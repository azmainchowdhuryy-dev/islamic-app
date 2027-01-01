import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_app/core/navigation/noor_navigator.dart';
import 'package:islamic_app/core/services/friday_reminders.dart';
import 'package:islamic_app/core/services/noor_notification_service.dart';
import 'package:islamic_app/core/services/prefs.dart';
import 'package:islamic_app/core/time/prayer_clock.dart';
import 'package:islamic_app/features/home/widgets/friday_kahf_dialog.dart';
import 'package:islamic_app/features/home/models/home_city.dart';
import 'package:islamic_app/features/quran/screens/short_surahs_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() async {
    await loadPrayerCountries();
  });

  test(
    'Friday reminders use local weekdays, wall-clock time and next week after firing',
    () {
      final dhaka = prayerZone('Asia/Dhaka');
      final london = prayerZone('Europe/London');
      final thursday = DateTime.utc(2026, 12, 10, 10);
      final slots =
          FridayReminder.values
              .map((r) => r.nextAfter(thursday, dhaka))
              .toList();
      expect(slots.map((d) => (d.weekday, d.hour, d.minute)), [
        (DateTime.thursday, 20, 0),
        (DateTime.thursday, 21, 0),
        (DateTime.friday, 10, 0),
        (DateTime.friday, 10, 0),
        (DateTime.friday, 15, 0),
        (DateTime.friday, 15, 30),
      ]);
      expect(
        FridayReminder.thursdayKahf
            .nextAfter(DateTime.utc(2026, 12, 10, 14), dhaka)
            .day,
        17,
      );
      final nextWeek = FridayReminder.fridayDarud.nextAfter(slots.last, dhaka);
      expect((nextWeek.day, nextWeek.hour, nextWeek.minute), (18, 15, 30));
      final afterSpringClockChange = FridayReminder.fridayKahf.nextAfter(
        DateTime.utc(2026, 3, 27, 11),
        london,
      );
      expect(
        (
          afterSpringClockChange.day,
          afterSpringClockChange.hour,
          afterSpringClockChange.timeZoneOffset,
        ),
        (3, 10, const Duration(hours: 1)),
      );
    },
  );

  testWidgets(
    'Weekly alarms use stable IDs; cold and warm taps open the exact reader or guide',
    (tester) async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      AndroidFlutterLocalNotificationsPlugin.registerWith();
      SharedPreferences.setMockInitialValues({
        'home_city': 'gb_london',
        'notifications_prayer_enabled': true,
        'lang': 'en',
      });
      final prefs = await SharedPreferences.getInstance();
      final pending = <int, Map<String, Object?>>{};
      const channel = MethodChannel(
        'dexterous.com/flutter/local_notifications',
      );
      final messenger = tester.binding.defaultBinaryMessenger;
      Map<String, dynamic> response(String payload) => {
        'notificationId': 30012,
        'notificationResponseType': 0,
        'payload': payload,
      };
      const widget = MethodChannel('noori/widget');
      final widgetCalls = <String>[];
      messenger.setMockMethodCallHandler(widget, (call) async {
        widgetCalls.add(call.method);
        return null;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(widget, null));
      messenger.setMockMethodCallHandler(channel, (call) async {
        switch (call.method) {
          case 'initialize':
            return true;
          case 'getNotificationAppLaunchDetails':
            return {
              'notificationLaunchedApp': true,
              'notificationResponse': response(fridayKahfPayload),
            };
          case 'zonedSchedule':
            final args = (call.arguments as Map).cast<String, Object?>();
            pending[args['id']! as int] = args;
            return null;
          case 'pendingNotificationRequests':
            return pending.values.toList();
          case 'cancel':
            pending.remove((call.arguments as Map)['id'] as int);
            return null;
          default:
            return null;
        }
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

      late final NoorNotificationService service;
      await tester.runAsync(() async {
        service = NoorNotificationService.instance;
        await service
            .initialize(); // Android sends the cold-start payload before Flutter has a navigator.
        await service.syncFromPreferences(prefs);
        expect(widgetCalls, ['update', 'synced']);
        final weekly = pending.values.where(
          (alarm) =>
              alarm['matchDateTimeComponents'] ==
              DateTimeComponents.dayOfWeekAndTime.index,
        );
        expect(weekly.map((alarm) => alarm['id']), [
          30011,
          30014,
          30012,
          30015,
          30016,
          30013,
        ]);
        expect(weekly.map((alarm) => alarm['payload']), [
          fridayKahfPayload,
          fridayDarudPayload,
          fridayKahfPayload,
          fridayDarudPayload,
          fridayKahfPayload,
          fridayDarudPayload,
        ]);
        expect(
          weekly.every((alarm) => alarm['timeZoneName'] == 'Europe/London'),
          isTrue,
        );
        expect(weekly.last['title'], 'Friday salawat reminder');

        await prefs.setString('home_city', 'dhaka');
        await service.syncFromPreferences(prefs);
        expect(weekly.map((alarm) => alarm['id']), [
          30011,
          30014,
          30012,
          30015,
          30016,
          30013,
        ]);
        expect(
          weekly.every((alarm) => alarm['timeZoneName'] == 'Asia/Dhaka'),
          isTrue,
        );
        await prefs.setBool(fridayReminderPreference, false);
        await service.syncFromPreferences(prefs);
        expect(weekly, isEmpty);
        expect(
          pending.values.any((alarm) => (alarm['id'] as int) < 30000),
          isTrue,
        );
      });

      const fixture = ShortSurah(
        number: 18,
        nameBn: 'আল-কাহফ',
        nameAr: 'الكهف',
        ayahCount: 1,
        verses: [
          ShortSurahVerse(
            number: 1,
            arabic: 'الحمد لله',
            translation: 'সব প্রশংসা আল্লাহর।',
            translationNotes: '',
          ),
        ],
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPrefsProvider.overrideWithValue(prefs),
            fridayKahfReaderProvider(true).overrideWith((ref) async => fixture),
          ],
          child: MaterialApp(
            navigatorKey: noorNavigatorKey,
            home: const Scaffold(body: Center(child: Text('Noor Home'))),
          ),
        ),
      );
      service.consumePendingNotificationNavigation();
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<ShortSurahDetailScreen>(find.byType(ShortSurahDetailScreen))
            .surah
            .number,
        18,
      );
      await tester.pageBack();
      await tester.pumpAndSettle();

      Future<void> nativeTap(String payload) async {
        await messenger.handlePlatformMessage(
          channel.name,
          const StandardMethodCodec().encodeMethodCall(
            MethodCall('didReceiveNotificationResponse', response(payload)),
          ),
          (_) {},
        );
        await tester.pumpAndSettle();
      }

      await nativeTap(fridayDarudPayload);
      expect(find.byKey(const Key('friday_darud_screen')), findsOneWidget);
      expect(find.text('Friday salawat'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await nativeTap(fridayKahfPayload);
      expect(
        tester
            .widget<ShortSurahDetailScreen>(find.byType(ShortSurahDetailScreen))
            .surah
            .number,
        18,
      );
    },
  );
}
