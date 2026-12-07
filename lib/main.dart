import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'core/services/prefs.dart';
import 'core/services/first_run_language.dart';
import 'core/services/noor_notification_service.dart';
import 'core/services/firebase_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Authentication is optional until Firebase Android configuration is added.
  // A missing Firebase config must never block Noor's offline features.
  await NoorFirebase.initialize();
  final prefs = await SharedPreferences.getInstance();
  final showLanguagePicker = await needsFirstRunLanguagePicker(prefs);
  await NoorNotificationService.instance.initialize();
  await NoorNotificationService.instance.syncFromPreferences(prefs);
  runApp(
    ProviderScope(
      overrides: [sharedPrefsProvider.overrideWithValue(prefs)],
      child: IslamicApp(showLanguagePicker: showLanguagePicker),
    ),
  );
}
