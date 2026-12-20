import 'core/services/app_health.dart';
import 'package:flutter/services.dart';
import 'core/services/noor_notification_service.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/services/prefs.dart';
import 'core/services/first_run_language.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  AppHealth.start();
  // Authentication starts on demand, after the local home is ready.
  // A missing Firebase config must never block Noor's offline features.
  // Keep the branded native launch window until the app's first frame.

  final prefs = await SharedPreferences.getInstance();
  AppHealth.attach(prefs);
  final saved = prefs.getStringList('noor_saved_hadith_ids');
  if (saved != null && saved.contains('bukhari-6116')) {
    await prefs.setStringList(
      'noor_saved_hadith_ids',
      (saved.toSet()
            ..remove('bukhari-6116')
            ..add('nawawi-16'))
          .toList(),
    );
  }
  final showLanguagePicker = await needsFirstRunLanguagePicker(prefs);

  runApp(
    ProviderScope(
      overrides: [sharedPrefsProvider.overrideWithValue(prefs)],
      child: IslamicApp(showLanguagePicker: showLanguagePicker),
    ),
  );
}

/// Android's periodic job has its own engine and preference cache.
@pragma('vm:entry-point')
Future<void> refreshNooriSchedule() async {
  WidgetsFlutterBinding.ensureInitialized();
  var ok = false;
  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload();
    await NoorNotificationService.instance.syncFromPreferences(prefs);
    ok = true;
  } catch (_) {
    ok = false;
  } finally {
    await const MethodChannel('noori/widget').invokeMethod<void>('done', ok);
  }
}
