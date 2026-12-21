import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_app/core/services/noor_notification_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'Disabling reminders during a London sync removes all pending prayer alerts',
    () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      AndroidFlutterLocalNotificationsPlugin.registerWith();
      SharedPreferences.setMockInitialValues({
        'home_city': 'gb_london',
        'notifications_prayer_enabled': true,
      });
      final prefs = await SharedPreferences.getInstance();
      final firstSchedule = Completer<void>();
      final releaseFirstSchedule = Completer<void>();
      final pending = <int, Map<String, Object?>>{};
      String? zone;
      const channel = MethodChannel(
        'dexterous.com/flutter/local_notifications',
      );
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      const widget = MethodChannel('noori/widget');
      final widgetCalls = <String>[];
      messenger.setMockMethodCallHandler(widget, (call) async {
        widgetCalls.add(call.method);
        return null;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(widget, null));
      messenger.setMockMethodCallHandler(channel, (call) async {
        switch (call.method) {
          case 'zonedSchedule':
            final args = (call.arguments as Map).cast<String, Object?>();
            if (!firstSchedule.isCompleted) {
              zone = args['timeZoneName'] as String?;
              firstSchedule.complete();
              await releaseFirstSchedule.future;
            }
            pending[args['id'] as int] = args;
            return null;
          case 'pendingNotificationRequests':
            return pending.values.toList();
          case 'cancel':
            pending.remove((call.arguments as Map)['id'] as int);
            return null;
          case 'initialize':
            return true;
          default:
            return null;
        }
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

      final service = NoorNotificationService.instance;
      final old = service.syncFromPreferences(prefs);
      await firstSchedule.future.timeout(const Duration(seconds: 5));
      await prefs.setBool('notifications_prayer_enabled', false);
      final latest = service.syncFromPreferences(prefs);
      // Without serialization the latest cancel can run before this schedule.
      await Future<void>.delayed(Duration.zero);
      releaseFirstSchedule.complete();
      await Future.wait([old, latest]);
      expect(widgetCalls, ['update', 'synced', 'update', 'synced']);
      expect(zone, 'Europe/London');
      expect(pending, isEmpty);
    },
  );
}
