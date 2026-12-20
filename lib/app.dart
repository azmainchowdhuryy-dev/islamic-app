import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/theme/app_theme.dart';
import 'features/settings/providers/settings_provider.dart';
import 'features/settings/screens/first_run_language_screen.dart';
import 'shared/widgets/main_shell.dart';
import 'core/navigation/noor_navigator.dart';

class IslamicApp extends ConsumerWidget {
  const IslamicApp({super.key, this.showLanguagePicker = false});

  final bool showLanguagePicker;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(settingsProvider);
    return MaterialApp(
      navigatorKey: noorNavigatorKey,
      title: 'Noori: Quran & Prayer Times',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: s.themeMode,
      locale: Locale(s.lang),
      supportedLocales: const [
        Locale('bn'),
        Locale('en'),
        Locale('ur'),
        Locale('hi'),
        Locale('ar'),
      ],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      builder:
          (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(
                MediaQuery.textScalerOf(context).scale(14) > 14
                    ? (MediaQuery.textScalerOf(context).scale(14) / 14)
                        .clamp(s.fontScale, 1.6)
                        .toDouble()
                    : s.fontScale,
              ),
            ),
            child: Directionality(
              textDirection: TextDirection.ltr,
              child: child!,
            ),
          ),
      home: FirstRunLanguageGate(
        enabled: showLanguagePicker,
        child: const MainShell(),
      ),
    );
  }
}
