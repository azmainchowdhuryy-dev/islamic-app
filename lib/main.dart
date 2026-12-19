import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'shared/widgets/noori_launch.dart';
import 'core/services/prefs.dart';
import 'core/services/first_run_language.dart';
import 'core/services/firebase_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Authentication is optional until Firebase Android configuration is added.
  // A missing Firebase config must never block Noor's offline features.
  final firebase = NoorFirebase.initialize();
  final prefs = await SharedPreferences.getInstance();
  final savedLanguage = prefs.getString('lang');
  final deviceLanguage =
      WidgetsBinding.instance.platformDispatcher.locale.languageCode;
  runApp(NooriLaunch(language: savedLanguage ?? deviceLanguage));
  final brandVisible = WidgetsBinding.instance.endOfFrame.then(
    (_) => Future<void>.delayed(const Duration(milliseconds: 400)),
  );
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
  await firebase;
  await brandVisible;
  runApp(
    ProviderScope(
      overrides: [sharedPrefsProvider.overrideWithValue(prefs)],
      child: IslamicApp(showLanguagePicker: showLanguagePicker),
    ),
  );
}
