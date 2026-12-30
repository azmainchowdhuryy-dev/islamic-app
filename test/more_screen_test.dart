import 'package:flutter/services.dart';
import 'package:islamic_app/features/settings/providers/settings_provider.dart';
import 'package:islamic_app/core/time/bangladesh_clock.dart';
import 'package:islamic_app/core/theme/app_theme.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamic_app/core/services/prefs.dart';
import 'package:islamic_app/features/settings/screens/more_screen.dart';
import 'package:islamic_app/features/settings/screens/logo_preview_screen.dart';
import 'package:islamic_app/features/auth/screens/account_screen.dart';
import 'package:islamic_app/shared/widgets/islamic_logo_widget.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('More screen uses the approved app logo and keeps settings', (
    tester,
  ) async {
    AndroidFlutterLocalNotificationsPlugin.registerWith();
    const alerts = MethodChannel('dexterous.com/flutter/local_notifications');
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(alerts, (call) async {
      return switch (call.method) {
        'initialize' ||
        'areNotificationsEnabled' ||
        'canScheduleExactNotifications' => true,
        'getNotificationChannels' => <Map<String, Object?>>[],
        'getNotificationAppLaunchDetails' => null,
        _ => throw MissingPluginException(call.method),
      };
    });
    addTearDown(() => messenger.setMockMethodCallHandler(alerts, null));
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPrefsProvider.overrideWithValue(prefs)],
        child: const MaterialApp(home: MoreScreen()),
      ),
    );
    await tester.pumpAndSettle();

    final accountLogo = find.descendant(
      of: find.byKey(const Key('more_logo_preview')),
      matching: find.byType(IslamicAppLogo),
    );
    expect(accountLogo, findsOneWidget);
    final logoImage = tester.widget<Image>(
      find.descendant(of: accountLogo, matching: find.byType(Image)),
    );
    expect(logoImage.image, isA<AssetImage>());
    expect(
      (logoImage.image as AssetImage).assetName,
      'assets/images/noor_mosque_roundel.webp',
    );

    await tester.tap(find.byKey(const Key('more_logo_preview')));
    await tester.pumpAndSettle();

    expect(find.byType(LogoPreviewScreen), findsOneWidget);
    expect(
      tester.widget<Scaffold>(find.byType(Scaffold).last).backgroundColor,
      Colors.white,
    );
    expect(
      find.descendant(
        of: find.byType(LogoPreviewScreen),
        matching: find.byType(Image),
      ),
      findsNWidgets(1),
    );

    Navigator.of(tester.element(find.byType(LogoPreviewScreen))).pop();
    await tester.pumpAndSettle();

    expect(find.text('আরও'), findsNothing);
    expect(tester.widget<AppBar>(find.byType(AppBar)).bottom, isNull);
    expect(find.byIcon(Icons.notifications_none_rounded), findsOneWidget);
    expect(find.byKey(const Key('more_amal_dashboard')), findsOneWidget);
    expect(find.text('Google দিয়ে লগইন'), findsOneWidget);

    // Worship stays first, followed by compact sign-in, profile and progress.
    final logoY =
        tester.getTopLeft(find.byKey(const Key('more_logo_preview'))).dy;
    final loginY = tester.getTopLeft(find.byKey(const Key('more_login'))).dy;
    final dashboardY =
        tester.getTopLeft(find.byKey(const Key('more_progress_dashboard'))).dy;
    expect((loginY - logoY).abs(), lessThan(75));
    final cardY =
        tester.getTopLeft(find.byKey(const Key('more_amal_dashboard'))).dy;
    expect(cardY, lessThan(loginY));
    final profileY =
        tester.getTopLeft(find.byKey(const Key('more_personal_profile'))).dy;
    expect(profileY, greaterThan(loginY));
    expect(dashboardY, greaterThan(profileY));
    expect(find.byKey(const Key('today_quran_reading_card')), findsOneWidget);
    expect(find.byKey(const Key('saved_bookmarks_entry')), findsOneWidget);
    expect(find.text('Noor Pro'), findsNothing);

    await tester.tap(find.byKey(const Key('more_login')));
    await tester.pumpAndSettle();
    expect(find.byType(AccountScreen), findsOneWidget);
    expect(find.textContaining('অ্যাকাউন্ট ঐচ্ছিক'), findsOneWidget);
    final signIn = find.byKey(const Key('account_google_sign_in'));
    expect(signIn, findsOneWidget);
    expect(tester.widget<OutlinedButton>(signIn).onPressed, isNotNull);
    expect(find.byKey(const Key('account_local_data_notice')), findsOneWidget);
    expect(find.text('Google দিয়ে চালিয়ে যান'), findsOneWidget);
    Navigator.of(tester.element(find.byType(AccountScreen))).pop();
    await tester.pumpAndSettle();

    final teaser = find.byKey(const Key('more_ramadan_corner'));
    await tester.scrollUntilVisible(
      teaser,
      100,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(teaser, findsOneWidget);
    final dashboard = find.byKey(const Key('more_utility_dashboard'));
    final entries = {
      'settings': find.text('ভাষা'),
      'notifications': find.byKey(const Key('prayer_notifications_switch')),
      'help': find.byKey(const Key('more_privacy_policy')),
      'donate': find.text('bKash'),
    };
    for (final entry in entries.entries) {
      final tile = find.descendant(
        of: dashboard,
        matching: find.byKey(Key('more_${entry.key}')),
      );
      await tester.scrollUntilVisible(
        tile,
        120,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(tile);
      await tester.pumpAndSettle();
      for (var i = 0; i < 4 && tile.hitTestable().evaluate().isEmpty; i++) {
        await tester.drag(
          find.byKey(const Key('more_scroll')),
          const Offset(0, -140),
        );
        await tester.pumpAndSettle();
      }
      await tester.tap(tile);
      await tester.pumpAndSettle();
      expect(find.byKey(Key('more_utility_${entry.key}')), findsOneWidget);
      expect(entry.value, findsOneWidget);
      if (entry.key == 'settings') {
        expect(find.text('আমার আমল ও জামাত'), findsNothing);
        expect(find.text('থিম'), findsOneWidget);
        expect(find.text('ফন্টের আকার'), findsOneWidget);
      }
      if (entry.key == 'notifications') {
        final panel = find.byKey(const Key('noori_notification_status'));
        expect(panel, findsOneWidget);
        expect(
          find.descendant(of: panel, matching: find.byIcon(Icons.check_circle)),
          findsNWidgets(2),
        );
      }
      if (entry.key == 'donate') {
        final purpose = find.byKey(const Key('donation_purpose'));
        expect(
          find.text('আপনার অনুদানের অর্থ নূরী অ্যাপের ভবিষ্যৎ উন্নয়ন ও মানুষের কল্যাণে ব্যয় করা হবে।'),
          findsOneWidget,
        );
        expect(tester.getBottomLeft(purpose).dy, lessThan(tester.getTopLeft(entry.value).dy));
      }
      if (entry.key == 'help') {
        expect(find.byKey(const Key('more_account_deletion')), findsOneWidget);
      }
      await tester.tap(find.byKey(const Key('more_utility_back')));
      await tester.pumpAndSettle();
      expect(dashboard, findsOneWidget);
    }
  });

  testWidgets('More stays usable during repeated scrolling and refresh', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({'lang': 'bn'});
    final prefs = await SharedPreferences.getInstance();
    final container = ProviderContainer(
      overrides: [
        sharedPrefsProvider.overrideWithValue(prefs),
        appClockProvider.overrideWithValue(() => DateTime(2026, 12, 21, 18, 2)),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: Consumer(
          builder: (context, ref, _) {
            final settings = ref.watch(settingsProvider);
            return MaterialApp(
              theme: AppTheme.light,
              darkTheme: AppTheme.dark,
              themeMode: settings.themeMode,
              builder:
                  (context, child) => MediaQuery(
                    data: MediaQuery.of(context).copyWith(
                      textScaler: TextScaler.linear(settings.fontScale),
                    ),
                    child: child!,
                  ),
              home: const MoreScreen(),
            );
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    final list = find.byKey(const Key('more_scroll'));
    final scrollable =
        find.descendant(of: list, matching: find.byType(Scrollable)).first;
    for (final mode in [ThemeMode.dark, ThemeMode.light]) {
      container.read(settingsProvider.notifier).setThemeMode(mode);
      for (final scale in [1.0, 1.4]) {
        container.read(settingsProvider.notifier).setFontScale(scale);
        await tester.pumpAndSettle();
        expect(
          Theme.of(tester.element(list)).brightness,
          mode == ThemeMode.dark ? Brightness.dark : Brightness.light,
        );
        expect(
          MediaQuery.textScalerOf(tester.element(list)).scale(10),
          closeTo(scale * 10, 0.01),
        );
        for (var round = 0; round < 3; round++) {
          for (final delta in [-900.0, -900.0, 900.0, 900.0]) {
            await tester.fling(list, Offset(0, delta), 2500);
            await tester.pump(const Duration(milliseconds: 30));
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
            expect(find.byType(ErrorWidget), findsNothing);
          }
          await tester.pump(const Duration(minutes: 1));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }
        await tester.scrollUntilVisible(
          find.byKey(const Key('more_donate')),
          250,
          scrollable: scrollable,
        );
        expect(find.byKey(const Key('more_utility_dashboard')), findsOneWidget);
        await tester.scrollUntilVisible(
          find.byKey(const Key('more_amal_dashboard')),
          -250,
          scrollable: scrollable,
        );
        expect(find.byKey(const Key('more_amal_dashboard')), findsOneWidget);
        expect(find.byKey(const Key('more_login')), findsOneWidget);
      }
    }
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
