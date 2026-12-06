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
import 'package:shared_preferences/shared_preferences.dart';

void main() {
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

    final navigation =
        tester.widget<NavigationBarTheme>(find.byType(NavigationBarTheme)).data;

    expect(navigation.backgroundColor!.computeLuminance(), lessThan(.18));
    expect(navigation.indicatorColor!.computeLuminance(), lessThan(.18));
    expect(
      navigation.labelTextStyle!.resolve({WidgetState.selected})!.color,
      const Color(0xFFFFD878),
    );
    expect(
      navigation.labelTextStyle!.resolve(<WidgetState>{})!.color,
      const Color(0xFFFFF5DD),
    );
    expect(
      navigation.iconTheme!.resolve({WidgetState.selected})!.color,
      const Color(0xFFFFD878),
    );
    expect(
      navigation.iconTheme!.resolve(<WidgetState>{})!.color,
      const Color(0xFFFFF5DD),
    );
  });
}
