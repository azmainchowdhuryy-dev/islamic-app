import 'package:flutter_local_notifications/flutter_local_notifications.dart'
    show AndroidFlutterLocalNotificationsPlugin;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_app/app.dart';
import 'package:islamic_app/core/services/prefs.dart';
import 'package:islamic_app/core/theme/app_theme.dart';
import 'package:islamic_app/features/settings/screens/more_screen.dart';
import 'package:islamic_app/features/settings/widgets/more_utility_panel.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  AndroidFlutterLocalNotificationsPlugin.registerWith();
  testWidgets('the Light selector changes More and its utility routes live', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(420, 950);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPrefsProvider.overrideWithValue(prefs)],
        child: const IslamicApp(),
      ),
    );
    Future<void> renderTransition() async {
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
    }

    await renderTransition();

    await tester.tap(find.byKey(const Key('noor-nav-4')));
    await renderTransition();

    Future<void> openTile(String name) async {
      final tile = find.byKey(Key('more_$name'));
      final list = find.descendant(
        of: find.byKey(const Key('more_scroll')),
        matching: find.byType(Scrollable),
      ).first;
      await tester.scrollUntilVisible(tile, 120, scrollable: list);
      await Scrollable.ensureVisible(tester.element(tile), alignment: .5);
      await renderTransition();
      await tester.tap(tile);
      await renderTransition();
    }

    await openTile('settings');
    final modePicker = find.byType(DropdownButton<ThemeMode>);
    final settingsBody = find.byKey(const Key('more_utility_settings'));
    final utilityScaffold = find.descendant(
      of: find.byType(MoreUtilityPage),
      matching: find.byType(Scaffold),
    );
    expect(Theme.of(tester.element(settingsBody)).brightness, Brightness.dark);
    final before = tester.widget<Scaffold>(utilityScaffold).backgroundColor;

    await tester.tap(modePicker);
    await renderTransition();
    await tester.tap(find.text('লাইট').last);
    await renderTransition();
    expect(Theme.of(tester.element(settingsBody)).brightness, Brightness.light);
    expect(prefs.getInt('theme'), ThemeMode.light.index);
    expect(
      tester.widget<Scaffold>(utilityScaffold).backgroundColor,
      AppTheme.light.scaffoldBackgroundColor,
    );
    expect(
      tester.widget<Scaffold>(utilityScaffold).backgroundColor,
      isNot(before),
    );

    await tester.tap(find.byKey(const Key('more_utility_back')));
    await renderTransition();
    final moreScaffold = find.descendant(
      of: find.byType(MoreScreen),
      matching: find.byType(Scaffold),
    );
    expect(
      tester.widget<Scaffold>(moreScaffold).backgroundColor,
      AppTheme.light.scaffoldBackgroundColor,
    );
    final dashboard = find.byType(MoreUtilityDashboard);
    expect(Theme.of(tester.element(dashboard)).brightness, Brightness.light);

    await openTile('notifications');
    final notificationSwitch = find.byKey(
      const Key('prayer_notifications_switch'),
    );
    expect(
      Theme.of(tester.element(notificationSwitch)).brightness,
      Brightness.light,
    );
    expect(tester.takeException(), isNull);
  });
}
