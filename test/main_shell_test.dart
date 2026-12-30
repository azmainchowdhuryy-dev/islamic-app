import 'package:flutter_local_notifications/flutter_local_notifications.dart'
    show AndroidFlutterLocalNotificationsPlugin;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:islamic_app/core/services/prefs.dart';
import 'package:islamic_app/core/theme/app_theme.dart';
import 'package:islamic_app/features/hadith/models/hadith.dart';
import 'package:islamic_app/features/hadith/providers/hadith_provider.dart';
import 'package:islamic_app/features/hadith/screens/hadith_dua_screen.dart';
import 'package:islamic_app/features/home/models/home_city.dart';
import 'package:islamic_app/shared/widgets/main_shell.dart';
import 'package:islamic_app/shared/widgets/noor_navigation_bar.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  AndroidFlutterLocalNotificationsPlugin.registerWith();
  testWidgets(
    'prayer notification prompt uses the original first-open deadline after app restart',
    (tester) async {
      final firstOpen = DateTime.now().subtract(const Duration(minutes: 2));
      SharedPreferences.setMockInitialValues({
        'noor_first_open_at': firstOpen.millisecondsSinceEpoch,
      });
      final prefs = await SharedPreferences.getInstance();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPrefsProvider.overrideWithValue(prefs),
            homeCitiesProvider.overrideWith(
              (ref) => const [
                HomeCity(
                  id: 'dhaka',
                  nameBn: 'ঢাকা',
                  nameEn: 'Dhaka',
                  lat: 23.8103,
                  lng: 90.4125,
                ),
              ],
            ),
            hadithListProvider.overrideWith((ref) => <Hadith>[]),
            verifiedDuasProvider.overrideWith(
              (ref) => <Map<String, dynamic>>[],
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            home: const MainShell(),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      expect(
        find.byKey(const Key('prayer_notification_prompt_agree')),
        findsOneWidget,
      );
    },
  );

  testWidgets('bottom navigation has readable Light-theme colors', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPrefsProvider.overrideWithValue(prefs),
          homeCitiesProvider.overrideWith(
            (ref) => const [
              HomeCity(
                id: 'dhaka',
                nameBn: 'ঢাকা',
                nameEn: 'Dhaka',
                lat: 23.8103,
                lng: 90.4125,
              ),
            ],
          ),
          hadithListProvider.overrideWith((ref) => <Hadith>[]),
          verifiedDuasProvider.overrideWith((ref) => <Map<String, dynamic>>[]),
        ],
        child: MaterialApp(
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          themeMode: ThemeMode.light,
          home: const MainShell(),
        ),
      ),
    );
    await tester.pump();

    final finder = find.byType(NoorNavigationBar);
    expect(tester.widget<NoorNavigationBar>(finder).selectedIndex, 0);
    expect(tester.getSize(finder).height, lessThan(125));
    expect(find.byKey(const Key('next_prayer_arc')), findsOneWidget);
    final indicator = find.byKey(const ValueKey('noor-nav-indicator'));
    final starting = tester.getCenter(
      find.descendant(
        of: indicator,
        matching: find.byType(FractionallySizedBox),
      ),
    );
    await tester.tap(find.byKey(const Key('noor-nav-3')));
    await tester.pump();
    expect(tester.widget<NoorNavigationBar>(finder).selectedIndex, 3);
    await tester.pump(const Duration(milliseconds: 260));
    final ending = tester.getCenter(
      find.descendant(
        of: indicator,
        matching: find.byType(FractionallySizedBox),
      ),
    );
    expect(ending.dx, greaterThan(starting.dx));
    expect(tester.takeException(), isNull);
  });
}
